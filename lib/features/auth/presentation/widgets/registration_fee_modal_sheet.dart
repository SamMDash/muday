import 'package:flutter/material.dart';
import 'package:zemen/features/auth/presentation/screens/registration_fee_screen.dart';

Future<bool?> showRegistrationFeeModalSheet(
  BuildContext context, {
  double feeAmount = 9.99,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 580),
    backgroundColor: Colors.transparent,
    builder: (context) {
      return FractionallySizedBox(
        heightFactor: 0.94,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: RegistrationFeeScreen(
            feeAmount: feeAmount,
            isModalBottomSheet: true,
          ),
        ),
      );
    },
  );
}
