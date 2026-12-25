import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Drains the typed SQLite outbox through explicit domain-owned handlers.
/// Unknown mutation types remain queued; no arbitrary table writes are allowed.
class LocalOutboxProcessor {
  LocalOutboxProcessor._();

  static final LocalOutboxProcessor instance = LocalOutboxProcessor._();
  static final LocalEntityStore _store = LocalEntityStore();
  static final ModuleLogger _logger =
      AppLogger.getModuleLogger('LocalOutboxProcessor');

  bool _isProcessing = false;

  Future<bool> hasPendingCartSync(String ownerUserId) async {
    final row = await _store.getById('cart_sync', ownerUserId, expectedUserId: ownerUserId);
    return row != null && row.syncState == 'pending';
  }

  Future<bool> hasPendingWishlistSync(String ownerUserId) async {
    final row = await _store.getById('wishlist_sync', ownerUserId, expectedUserId: ownerUserId);
    return row != null && row.syncState == 'pending';
  }

  Future<int> processPending({int limit = 50}) async {
    if (_isProcessing) return 0;
    final client = Supabase.instance.client;
    final owner = client.auth.currentUser?.id;
    if (owner == null || client.auth.currentSession == null) return 0;

    _isProcessing = true;
    var completed = 0;
    try {
      final mutations = await _store.getPendingMutations(limit: limit, expectedUserId: owner);
      for (final row in mutations) {
        if (client.auth.currentUser?.id != owner ||
            client.auth.currentSession == null) {
          break;
        }

        final mutationId = row['mutation_id'] as String?;
        if (mutationId == null) continue;
        final mutationType = row['mutation_type'];
        try {
          if (row['owner_user_id'] != owner) continue;
          final entityType = row['entity_type'];
          final entityId = row['entity_id'];
          if (mutationType == 'chat_message_send' &&
              entityType == 'chat_message' &&
              entityId is String) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final messageId = payload['id']?.toString();
            final receiverId = payload['receiver_id']?.toString();
            final productId = payload['product_id']?.toString();
            final message = payload['message']?.toString() ?? '';
            final uuidPattern = RegExp(
              r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
              caseSensitive: false,
            );
            bool isUuid(String? value) =>
                value != null &&
                value.length == 36 &&
                uuidPattern.hasMatch(value);
            final productSnapshot = payload['product_snapshot'];

            final messageType = payload['type']?.toString();
            final isText = messageType == 'text';
            final isProductReference = messageType == 'product_reference';
            var validatedProductSnapshot = <String, dynamic>{};
            if (productSnapshot is Map) {
              validatedProductSnapshot =
                  Map<String, dynamic>.from(productSnapshot);
            }
            final snapshotId = validatedProductSnapshot['id']?.toString();
            final snapshotName =
                validatedProductSnapshot['name']?.toString().trim() ?? '';
            final snapshotPrice = double.tryParse(
              validatedProductSnapshot['price']?.toString() ?? '',
            );
            if (messageId != entityId ||
                !isUuid(messageId) ||
                payload['sender_id']?.toString() != owner ||
                !isUuid(receiverId) ||
                receiverId == owner ||
                (productId != null && !isUuid(productId)) ||
                (!isText && !isProductReference) ||
                (isText && message.trim().isEmpty) ||
                message.length > 4000 ||
                (isProductReference &&
                    (productId == null ||
                        snapshotId != productId ||
                        snapshotName.isEmpty ||
                        snapshotPrice == null ||
                        !snapshotPrice.isFinite ||
                        snapshotPrice < 0)) ||
                (productSnapshot != null && productSnapshot is! Map)) {
              throw const FormatException('Chat message outbox payload is invalid.');
            }

            final messageData = <String, dynamic>{
              'id': messageId,
              'product_id': productId,
              'sender_id': owner,
              'receiver_id': receiverId,
              'message': message,
              'type': messageType,
              if (productSnapshot is Map)
                'product_snapshot': validatedProductSnapshot,
            };
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            await client.from('chat_messages').upsert(
              messageData,
              onConflict: 'id',
              ignoreDuplicates: true,
            );
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }

            final confirmed = await client
                .from('chat_messages')
                .select('id, sender_id, receiver_id')
                .eq('id', messageId!)
                .maybeSingle();
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            if (confirmed == null ||
                confirmed['sender_id']?.toString() != owner ||
                confirmed['receiver_id']?.toString() != receiverId) {
              throw StateError('Chat message insert could not be confirmed.');
            }
            await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
            completed++;
            continue;
          }

          if (mutationType == 'chat_message_read_receipt' &&
              entityType == 'chat_message' &&
              entityId is String) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final messageId = payload['id']?.toString();
            final senderId = payload['sender_id']?.toString();
            final receiverId = payload['receiver_id']?.toString();
            final readAt = payload['read_at']?.toString();
            final uuidPattern = RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
              entityType == 'cart_sync' && entityId == owner) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final items = payload['items'];
            if (items is! List ||
                items.any(
                  (item) =>
                      item is! Map ||
                      (item['product_id'] ?? '').toString().isEmpty ||
                      int.tryParse((item['qty'] ?? '').toString()) == null ||
                      int.parse((item['qty'] ?? '0').toString()) < 1 ||
                      int.parse((item['qty'] ?? '0').toString()) > 99,
                )) {
              throw const FormatException('Cart outbox snapshot is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await client.from('carts').upsert({
              'user_id': owner,
              'cart_items': items,
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'user_id');
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
            completed++;
            continue;
          }
          if (mutationType != 'wishlist_upsert' ||
              entityType != 'wishlist_sync' || entityId != owner) {
            continue;
          }

          final payload = Map<String, dynamic>.from(
            jsonDecode(row['payload'] as String) as Map,
          );
          final items = payload['items'];
          if (items is! List) {
            throw const FormatException('Wishlist outbox payload is invalid.');
          }

          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          await client.from('wishlists').upsert({
            'user_id': owner,
            'wishlist_items': items,
            'updated_at': DateTime.now().toIso8601String(),
          }, onConflict: 'user_id');
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;

          await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
          completed++;
        } catch (error, stackTrace) {
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          final attempts = ((row['attempts'] as int?) ?? 0) + 1;
          final exponent = (attempts - 1).clamp(0, 10).toInt();
          final delaySeconds = (5 * (1 << exponent)).clamp(5, 3600).toInt();
          final message = error.toString();
          final lowerMessage = message.toLowerCase();
          final networkFailure = lowerMessage.contains('socket') ||
              lowerMessage.contains('network') ||
              lowerMessage.contains('connection') ||
              lowerMessage.contains('timeout') ||
              lowerMessage.contains('handshake') ||
              lowerMessage.contains('host lookup') ||
              lowerMessage.contains('failed to fetch') ||
              lowerMessage.contains('xmlhttprequest') ||
              lowerMessage.contains('networkerror') ||
              lowerMessage.contains('network request failed');
          final terminal = mutationType == 'chat_message_send' &&
              !networkFailure;
          try {
            await _store.recordMutationFailure(
              mutationId: mutationId,
              attempts: attempts,
              error: message.substring(
                0,
                message.length.clamp(0, 500).toInt(),
              ),
              delay: Duration(seconds: delaySeconds),
              terminal: terminal,
              expectedUserId: owner,
            );
          } catch (recordError, recordStack) {
            _logger.e(
              'Could not schedule outbox retry.',
              error: recordError,
              stackTrace: recordStack,
            );
          }
          _logger.e(
            terminal
                ? 'Chat outbox mutation failed permanently; user retry is available.'
                : 'Outbox mutation failed; retry scheduled.',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    } catch (error, stackTrace) {
      _logger.e(
        'Could not read pending local mutations.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isProcessing = false;
    }
    return completed;
  }
}
,
              caseSensitive: false,
            );
            if (messageId != entityId ||
                messageId == null ||
                !uuidPattern.hasMatch(messageId) ||
                receiverId != owner ||
                senderId == null ||
                !uuidPattern.hasMatch(senderId) ||
                senderId == owner ||
                readAt == null ||
                DateTime.tryParse(readAt) == null) {
              throw const FormatException('Chat read-receipt payload is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            final updated = await client
                .from('chat_messages')
                .update({'is_read': true, 'read_at': readAt})
                .eq('id', messageId)
                .eq('sender_id', senderId)
                .eq('receiver_id', owner)
                .or('is_read.eq.false,is_read.is.null')
                .select('id, receiver_id, is_read');
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            if (updated.isEmpty) {
              final existing = await client
                  .from('chat_messages')
                  .select('id, receiver_id, is_read')
                  .eq('id', messageId)
                  .eq('receiver_id', owner)
                  .maybeSingle();
              if (existing == null) {
                // The message was deleted while this receipt was queued. There
                // is no remaining server row to mark, so the intent is complete.
                await _store.acknowledgeMutation(
                  mutationId,
                  expectedUserId: owner,
                );
                completed++;
                continue;
              }
              if (existing['receiver_id']?.toString() != owner ||
                  existing['is_read'] != true) {
                throw StateError('Chat read receipt could not be confirmed.');
              }
            }
            await _store.acknowledgeMutation(
              mutationId,
              expectedUserId: owner,
            );
            completed++;
            continue;
          }

          if (mutationType == 'address_update' &&
              entityType == 'profile_address' &&
              entityId is String) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final addressId = payload['id']?.toString();
            if (addressId != entityId ||
                payload['user_id']?.toString() != owner ||
                addressId == null ||
                !RegExp(
                  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
              entityType == 'cart_sync' && entityId == owner) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final items = payload['items'];
            if (items is! List ||
                items.any(
                  (item) =>
                      item is! Map ||
                      (item['product_id'] ?? '').toString().isEmpty ||
                      int.tryParse((item['qty'] ?? '').toString()) == null ||
                      int.parse((item['qty'] ?? '0').toString()) < 1 ||
                      int.parse((item['qty'] ?? '0').toString()) > 99,
                )) {
              throw const FormatException('Cart outbox snapshot is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await client.from('carts').upsert({
              'user_id': owner,
              'cart_items': items,
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'user_id');
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
            completed++;
            continue;
          }
          if (mutationType != 'wishlist_upsert' ||
              entityType != 'wishlist_sync' || entityId != owner) {
            continue;
          }

          final payload = Map<String, dynamic>.from(
            jsonDecode(row['payload'] as String) as Map,
          );
          final items = payload['items'];
          if (items is! List) {
            throw const FormatException('Wishlist outbox payload is invalid.');
          }

          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          await client.from('wishlists').upsert({
            'user_id': owner,
            'wishlist_items': items,
            'updated_at': DateTime.now().toIso8601String(),
          }, onConflict: 'user_id');
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;

          await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
          completed++;
        } catch (error, stackTrace) {
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          final attempts = ((row['attempts'] as int?) ?? 0) + 1;
          final exponent = (attempts - 1).clamp(0, 10).toInt();
          final delaySeconds = (5 * (1 << exponent)).clamp(5, 3600).toInt();
          final message = error.toString();
          final lowerMessage = message.toLowerCase();
          final networkFailure = lowerMessage.contains('socket') ||
              lowerMessage.contains('network') ||
              lowerMessage.contains('connection') ||
              lowerMessage.contains('timeout') ||
              lowerMessage.contains('handshake') ||
              lowerMessage.contains('host lookup') ||
              lowerMessage.contains('failed to fetch') ||
              lowerMessage.contains('xmlhttprequest') ||
              lowerMessage.contains('networkerror') ||
              lowerMessage.contains('network request failed');
          final terminal = mutationType == 'chat_message_send' &&
              !networkFailure;
          try {
            await _store.recordMutationFailure(
              mutationId: mutationId,
              attempts: attempts,
              error: message.substring(
                0,
                message.length.clamp(0, 500).toInt(),
              ),
              delay: Duration(seconds: delaySeconds),
              terminal: terminal,
              expectedUserId: owner,
            );
          } catch (recordError, recordStack) {
            _logger.e(
              'Could not schedule outbox retry.',
              error: recordError,
              stackTrace: recordStack,
            );
          }
          _logger.e(
            terminal
                ? 'Chat outbox mutation failed permanently; user retry is available.'
                : 'Outbox mutation failed; retry scheduled.',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    } catch (error, stackTrace) {
      _logger.e(
        'Could not read pending local mutations.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isProcessing = false;
    }
    return completed;
  }
}
,
                  caseSensitive: false,
                ).hasMatch(addressId)) {
              throw const FormatException('Address update payload is invalid.');
            }
            final address = <String, dynamic>{
              'full_name': payload['full_name'] ?? '',
              'phone_number': payload['phone_number'] ?? '',
              'address_line1': payload['address_line1'] ?? '',
              'address_line2': payload['address_line2'],
              'city': payload['city'] ?? '',
              'state': payload['state'] ?? '',
              'postal_code': payload['postal_code'] ?? '',
              'country': payload['country'] ?? '',
              'is_default': payload['is_default'] == true,
            };
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            final saved = await client.rpc(
              'save_user_address',
              params: {'p_address_id': addressId, 'p_address': address},
            );
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            if (saved is! Map ||
                saved['id']?.toString() != addressId ||
                saved['user_id']?.toString() != owner) {
              throw StateError('Address update could not be confirmed.');
            }
            // Keep the newest optimistic local payload intact. A later
            // address edit may already be queued for this same entity.
            await _store.acknowledgeMutation(
              mutationId,
              expectedUserId: owner,
            );
            completed++;
            continue;
          }

          if (mutationType == 'address_set_default' &&
              entityType == 'profile_address' &&
              entityId is String) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final addressId = payload['id']?.toString();
            if (addressId != entityId ||
                payload['user_id']?.toString() != owner ||
                addressId == null ||
                !RegExp(
                  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
              entityType == 'cart_sync' && entityId == owner) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final items = payload['items'];
            if (items is! List ||
                items.any(
                  (item) =>
                      item is! Map ||
                      (item['product_id'] ?? '').toString().isEmpty ||
                      int.tryParse((item['qty'] ?? '').toString()) == null ||
                      int.parse((item['qty'] ?? '0').toString()) < 1 ||
                      int.parse((item['qty'] ?? '0').toString()) > 99,
                )) {
              throw const FormatException('Cart outbox snapshot is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await client.from('carts').upsert({
              'user_id': owner,
              'cart_items': items,
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'user_id');
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
            completed++;
            continue;
          }
          if (mutationType != 'wishlist_upsert' ||
              entityType != 'wishlist_sync' || entityId != owner) {
            continue;
          }

          final payload = Map<String, dynamic>.from(
            jsonDecode(row['payload'] as String) as Map,
          );
          final items = payload['items'];
          if (items is! List) {
            throw const FormatException('Wishlist outbox payload is invalid.');
          }

          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          await client.from('wishlists').upsert({
            'user_id': owner,
            'wishlist_items': items,
            'updated_at': DateTime.now().toIso8601String(),
          }, onConflict: 'user_id');
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;

          await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
          completed++;
        } catch (error, stackTrace) {
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          final attempts = ((row['attempts'] as int?) ?? 0) + 1;
          final exponent = (attempts - 1).clamp(0, 10).toInt();
          final delaySeconds = (5 * (1 << exponent)).clamp(5, 3600).toInt();
          final message = error.toString();
          final lowerMessage = message.toLowerCase();
          final networkFailure = lowerMessage.contains('socket') ||
              lowerMessage.contains('network') ||
              lowerMessage.contains('connection') ||
              lowerMessage.contains('timeout') ||
              lowerMessage.contains('handshake') ||
              lowerMessage.contains('host lookup') ||
              lowerMessage.contains('failed to fetch') ||
              lowerMessage.contains('xmlhttprequest') ||
              lowerMessage.contains('networkerror') ||
              lowerMessage.contains('network request failed');
          final terminal = mutationType == 'chat_message_send' &&
              !networkFailure;
          try {
            await _store.recordMutationFailure(
              mutationId: mutationId,
              attempts: attempts,
              error: message.substring(
                0,
                message.length.clamp(0, 500).toInt(),
              ),
              delay: Duration(seconds: delaySeconds),
              terminal: terminal,
              expectedUserId: owner,
            );
          } catch (recordError, recordStack) {
            _logger.e(
              'Could not schedule outbox retry.',
              error: recordError,
              stackTrace: recordStack,
            );
          }
          _logger.e(
            terminal
                ? 'Chat outbox mutation failed permanently; user retry is available.'
                : 'Outbox mutation failed; retry scheduled.',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    } catch (error, stackTrace) {
      _logger.e(
        'Could not read pending local mutations.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isProcessing = false;
    }
    return completed;
  }
}
,
                  caseSensitive: false,
                ).hasMatch(addressId)) {
              throw const FormatException('Default-address payload is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            final saved = await client.rpc(
              'set_user_default_address',
              params: {'p_address_id': addressId},
            );
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            if (saved is! Map ||
                saved['id']?.toString() != addressId ||
                saved['user_id']?.toString() != owner ||
                saved['is_default'] != true) {
              throw StateError('Default-address change could not be confirmed.');
            }
            // The optimistic local snapshot already contains this default
            // choice. Do not replace it with an older server response while
            // subsequent local mutations may be waiting behind this one.
            await _store.acknowledgeMutation(
              mutationId,
              expectedUserId: owner,
            );
            completed++;
            continue;
          }

          if (mutationType == 'delete' &&
              entityType == 'profile_address' &&
              entityId is String) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            if (payload['id']?.toString() != entityId ||
                payload['user_id']?.toString() != owner ||
                !RegExp(
                  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
              entityType == 'cart_sync' && entityId == owner) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final items = payload['items'];
            if (items is! List ||
                items.any(
                  (item) =>
                      item is! Map ||
                      (item['product_id'] ?? '').toString().isEmpty ||
                      int.tryParse((item['qty'] ?? '').toString()) == null ||
                      int.parse((item['qty'] ?? '0').toString()) < 1 ||
                      int.parse((item['qty'] ?? '0').toString()) > 99,
                )) {
              throw const FormatException('Cart outbox snapshot is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await client.from('carts').upsert({
              'user_id': owner,
              'cart_items': items,
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'user_id');
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
            completed++;
            continue;
          }
          if (mutationType != 'wishlist_upsert' ||
              entityType != 'wishlist_sync' || entityId != owner) {
            continue;
          }

          final payload = Map<String, dynamic>.from(
            jsonDecode(row['payload'] as String) as Map,
          );
          final items = payload['items'];
          if (items is! List) {
            throw const FormatException('Wishlist outbox payload is invalid.');
          }

          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          await client.from('wishlists').upsert({
            'user_id': owner,
            'wishlist_items': items,
            'updated_at': DateTime.now().toIso8601String(),
          }, onConflict: 'user_id');
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;

          await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
          completed++;
        } catch (error, stackTrace) {
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          final attempts = ((row['attempts'] as int?) ?? 0) + 1;
          final exponent = (attempts - 1).clamp(0, 10).toInt();
          final delaySeconds = (5 * (1 << exponent)).clamp(5, 3600).toInt();
          final message = error.toString();
          final lowerMessage = message.toLowerCase();
          final networkFailure = lowerMessage.contains('socket') ||
              lowerMessage.contains('network') ||
              lowerMessage.contains('connection') ||
              lowerMessage.contains('timeout') ||
              lowerMessage.contains('handshake') ||
              lowerMessage.contains('host lookup') ||
              lowerMessage.contains('failed to fetch') ||
              lowerMessage.contains('xmlhttprequest') ||
              lowerMessage.contains('networkerror') ||
              lowerMessage.contains('network request failed');
          final terminal = mutationType == 'chat_message_send' &&
              !networkFailure;
          try {
            await _store.recordMutationFailure(
              mutationId: mutationId,
              attempts: attempts,
              error: message.substring(
                0,
                message.length.clamp(0, 500).toInt(),
              ),
              delay: Duration(seconds: delaySeconds),
              terminal: terminal,
              expectedUserId: owner,
            );
          } catch (recordError, recordStack) {
            _logger.e(
              'Could not schedule outbox retry.',
              error: recordError,
              stackTrace: recordStack,
            );
          }
          _logger.e(
            terminal
                ? 'Chat outbox mutation failed permanently; user retry is available.'
                : 'Outbox mutation failed; retry scheduled.',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    } catch (error, stackTrace) {
      _logger.e(
        'Could not read pending local mutations.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isProcessing = false;
    }
    return completed;
  }
}
,
                  caseSensitive: false,
                ).hasMatch(entityId)) {
              throw const FormatException('Address deletion payload is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            await client
                .from('addresses')
                .delete()
                .eq('id', entityId)
                .eq('user_id', owner);
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            final remaining = await client
                .from('addresses')
                .select('id')
                .eq('id', entityId)
                .eq('user_id', owner)
                .maybeSingle();
            if (remaining != null) {
              throw StateError('Address deletion could not be confirmed.');
            }
            await _store.acknowledgeMutation(
              mutationId,
              expectedUserId: owner,
            );
            completed++;
            continue;
          }

          if (mutationType == 'notify_me_snapshot_upsert' &&
              entityType == 'notify_me_sync' &&
              entityId == owner) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final rawItems = payload['items'];
            final uuidPattern = RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
              entityType == 'cart_sync' && entityId == owner) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final items = payload['items'];
            if (items is! List ||
                items.any(
                  (item) =>
                      item is! Map ||
                      (item['product_id'] ?? '').toString().isEmpty ||
                      int.tryParse((item['qty'] ?? '').toString()) == null ||
                      int.parse((item['qty'] ?? '0').toString()) < 1 ||
                      int.parse((item['qty'] ?? '0').toString()) > 99,
                )) {
              throw const FormatException('Cart outbox snapshot is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await client.from('carts').upsert({
              'user_id': owner,
              'cart_items': items,
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'user_id');
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
            completed++;
            continue;
          }
          if (mutationType != 'wishlist_upsert' ||
              entityType != 'wishlist_sync' || entityId != owner) {
            continue;
          }

          final payload = Map<String, dynamic>.from(
            jsonDecode(row['payload'] as String) as Map,
          );
          final items = payload['items'];
          if (items is! List) {
            throw const FormatException('Wishlist outbox payload is invalid.');
          }

          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          await client.from('wishlists').upsert({
            'user_id': owner,
            'wishlist_items': items,
            'updated_at': DateTime.now().toIso8601String(),
          }, onConflict: 'user_id');
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;

          await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
          completed++;
        } catch (error, stackTrace) {
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          final attempts = ((row['attempts'] as int?) ?? 0) + 1;
          final exponent = (attempts - 1).clamp(0, 10).toInt();
          final delaySeconds = (5 * (1 << exponent)).clamp(5, 3600).toInt();
          final message = error.toString();
          final lowerMessage = message.toLowerCase();
          final networkFailure = lowerMessage.contains('socket') ||
              lowerMessage.contains('network') ||
              lowerMessage.contains('connection') ||
              lowerMessage.contains('timeout') ||
              lowerMessage.contains('handshake') ||
              lowerMessage.contains('host lookup') ||
              lowerMessage.contains('failed to fetch') ||
              lowerMessage.contains('xmlhttprequest') ||
              lowerMessage.contains('networkerror') ||
              lowerMessage.contains('network request failed');
          final terminal = mutationType == 'chat_message_send' &&
              !networkFailure;
          try {
            await _store.recordMutationFailure(
              mutationId: mutationId,
              attempts: attempts,
              error: message.substring(
                0,
                message.length.clamp(0, 500).toInt(),
              ),
              delay: Duration(seconds: delaySeconds),
              terminal: terminal,
              expectedUserId: owner,
            );
          } catch (recordError, recordStack) {
            _logger.e(
              'Could not schedule outbox retry.',
              error: recordError,
              stackTrace: recordStack,
            );
          }
          _logger.e(
            terminal
                ? 'Chat outbox mutation failed permanently; user retry is available.'
                : 'Outbox mutation failed; retry scheduled.',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    } catch (error, stackTrace) {
      _logger.e(
        'Could not read pending local mutations.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isProcessing = false;
    }
    return completed;
  }
}
,
              caseSensitive: false,
            );
            if (row['owner_user_id'] != owner || rawItems is! List ||
                rawItems.length > 200) {
              throw const FormatException('Notify-me snapshot is invalid.');
            }
            final seen = <String>{};
            final items = <Map<String, dynamic>>[];
            for (final raw in rawItems) {
              if (raw is! Map) {
                throw const FormatException('Notify-me item is invalid.');
              }
              final item = Map<String, dynamic>.from(raw);
              final itemId = item['id']?.toString();
              final productId = item['productId']?.toString();
              final size = item['size']?.toString() ?? '';
              final requestedAt = item['requestedAt']?.toString();
              if (itemId == null ||
                  !uuidPattern.hasMatch(itemId) ||
                  productId == null ||
                  !uuidPattern.hasMatch(productId) ||
                  size.length > 80 ||
                  requestedAt == null ||
                  DateTime.tryParse(requestedAt) == null ||
                  (item['price'] != null &&
                      (double.tryParse(item['price'].toString()) == null ||
                          !double.parse(item['price'].toString()).isFinite ||
                          double.parse(item['price'].toString()) < 0))) {
                throw const FormatException('Notify-me item payload is invalid.');
              }
              final key = '$productId:$size';
              if (!seen.add(key)) {
                throw const FormatException('Notify-me snapshot contains duplicates.');
              }
              items.add(item);
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            final saved = await client.from('wishlists').upsert({
              'user_id': owner,
              'notify_me_items': items,
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'user_id').select('user_id').single();
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) {
              break;
            }
            if (saved['user_id']?.toString() != owner) {
              throw StateError('Notify-me snapshot could not be confirmed.');
            }
            await _store.acknowledgeMutation(
              mutationId,
              expectedUserId: owner,
            );
            completed++;
            continue;
          }

          if (mutationType == 'cart_snapshot_upsert' &&
              entityType == 'cart_sync' && entityId == owner) {
            final payload = Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            );
            final items = payload['items'];
            if (items is! List ||
                items.any(
                  (item) =>
                      item is! Map ||
                      (item['product_id'] ?? '').toString().isEmpty ||
                      int.tryParse((item['qty'] ?? '').toString()) == null ||
                      int.parse((item['qty'] ?? '0').toString()) < 1 ||
                      int.parse((item['qty'] ?? '0').toString()) > 99,
                )) {
              throw const FormatException('Cart outbox snapshot is invalid.');
            }
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await client.from('carts').upsert({
              'user_id': owner,
              'cart_items': items,
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'user_id');
            if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
            await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
            completed++;
            continue;
          }
          if (mutationType != 'wishlist_upsert' ||
              entityType != 'wishlist_sync' || entityId != owner) {
            continue;
          }

          final payload = Map<String, dynamic>.from(
            jsonDecode(row['payload'] as String) as Map,
          );
          final items = payload['items'];
          if (items is! List) {
            throw const FormatException('Wishlist outbox payload is invalid.');
          }

          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          await client.from('wishlists').upsert({
            'user_id': owner,
            'wishlist_items': items,
            'updated_at': DateTime.now().toIso8601String(),
          }, onConflict: 'user_id');
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;

          await _store.acknowledgeMutation(mutationId, expectedUserId: owner);
          completed++;
        } catch (error, stackTrace) {
          if (client.auth.currentUser?.id != owner ||
                client.auth.currentSession == null) break;
          final attempts = ((row['attempts'] as int?) ?? 0) + 1;
          final exponent = (attempts - 1).clamp(0, 10).toInt();
          final delaySeconds = (5 * (1 << exponent)).clamp(5, 3600).toInt();
          final message = error.toString();
          final lowerMessage = message.toLowerCase();
          final networkFailure = lowerMessage.contains('socket') ||
              lowerMessage.contains('network') ||
              lowerMessage.contains('connection') ||
              lowerMessage.contains('timeout') ||
              lowerMessage.contains('handshake') ||
              lowerMessage.contains('host lookup') ||
              lowerMessage.contains('failed to fetch') ||
              lowerMessage.contains('xmlhttprequest') ||
              lowerMessage.contains('networkerror') ||
              lowerMessage.contains('network request failed');
          final terminal = mutationType == 'chat_message_send' &&
              !networkFailure;
          try {
            await _store.recordMutationFailure(
              mutationId: mutationId,
              attempts: attempts,
              error: message.substring(
                0,
                message.length.clamp(0, 500).toInt(),
              ),
              delay: Duration(seconds: delaySeconds),
              terminal: terminal,
              expectedUserId: owner,
            );
          } catch (recordError, recordStack) {
            _logger.e(
              'Could not schedule outbox retry.',
              error: recordError,
              stackTrace: recordStack,
            );
          }
          _logger.e(
            terminal
                ? 'Chat outbox mutation failed permanently; user retry is available.'
                : 'Outbox mutation failed; retry scheduled.',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    } catch (error, stackTrace) {
      _logger.e(
        'Could not read pending local mutations.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isProcessing = false;
    }
    return completed;
  }
}
