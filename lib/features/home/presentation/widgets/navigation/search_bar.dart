import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CustomSearchBar extends StatefulWidget {
  final VoidCallback? onNotificationTap;
  final bool showHistoryButton; // New property to control history button visibility

  const CustomSearchBar({
    super.key,
    this.onNotificationTap,
    this.showHistoryButton = false, // Default to false
  });

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;
  bool _isHovering = false;
  int _notificationCount = 3;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationController.reverse();
      } else if (status == AnimationStatus.dismissed) {
        _animationController.forward();
      }
    });
    
    // Start the animation
    _animationController.forward();
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30), // Rounded corners for a modern look
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _isHovering = true),
              onExit: (_) => setState(() => _isHovering = false),
              child: GestureDetector(
                onTap: () => context.push('/search'),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 44,
                  decoration: BoxDecoration(
                    color: _isHovering ? Colors.grey.shade100 : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _isHovering ? Colors.grey.shade300 : Colors.grey.shade200,
                      width: 1.5,
                    ),
                    boxShadow: _isHovering
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ]
                        : [],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search,
                          color: _isHovering ? Colors.black87 : Colors.grey.shade400,
                          size: 22, // Slightly larger icon for better visibility
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Search for products, brands and more',
                          style: TextStyle(
                            color: _isHovering ? Colors.black54 : Colors.grey.shade500,
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        Spacer(),
                        if (widget.showHistoryButton) // Conditionally show history button
                          Icon(
                            Icons.history,
                            color: Colors.grey.shade400,
                            size: 22,
                          ),
                        if (widget.showHistoryButton)
                          const SizedBox(width: 8),
                        Container(
                          width: 1,
                          height: 20,
                          color: Colors.grey.shade200,
                          margin: EdgeInsets.symmetric(horizontal: 8),
                        ),
                        Icon(
                          Icons.qr_code_scanner,
                          color: _isHovering ? Colors.black87 : Colors.grey.shade400,
                          size: 22, // Adjusted size for consistency
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  // Only pulse if there are notifications
                  final scale = _notificationCount > 0 ? _pulseAnimation.value : 1.0;

                  return Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isHovering ? Colors.grey.shade100 : Colors.transparent,
                    ),
                    child: Transform.scale(
                      scale: scale,
                      child: IconButton(
                        icon: Icon(
                          _notificationCount > 0
                              ? Icons.notifications
                              : Icons.notifications_outlined,
                          color: _notificationCount > 0 ? Colors.black87 : Colors.black54,
                        ),
                        onPressed: widget.onNotificationTap ?? () {
                          setState(() {
                            _notificationCount = 0; // Mark as read
                          });
                        },
                        padding: EdgeInsets.zero,
                        splashRadius: 24,
                      ),
                    ),
                  );
                },
              ),
              if (_notificationCount > 0)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.3),
                          spreadRadius: 0.5,
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    constraints: BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      _notificationCount.toString(),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class CustomSliverAppBar extends StatelessWidget {
  final ValueChanged<bool> onScroll; // New callback to notify scroll state

  const CustomSliverAppBar({
    super.key,
    required this.onScroll,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      title: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: 'FASHION',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w400,
                color: Colors.black,
                letterSpacing: 1.2,
              ),
            ),
            TextSpan(
              text: 'NOVAs',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.refresh, color: Colors.black, size: 24),
          onPressed: () {
            // Refresh functionality
          },
        ),
      ],
      floating: true,
      snap: true,
      onStretchTrigger: () async {
        onScroll(false); // Notify app bar is visible
      },
    );
  }
}