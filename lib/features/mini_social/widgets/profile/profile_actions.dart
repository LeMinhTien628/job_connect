import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_connect/config/enum/friend_status.dart';

class ProfileActions extends StatelessWidget {
  final VoidCallback onMessagePressed;
  final VoidCallback? onAddFriend;
  final VoidCallback? onUnfriend;
  final VoidCallback? onAcceptRequest;
  final VoidCallback? onCancelRequest;
  final FriendStatus friendStatus;
  final bool isLoading;

  const ProfileActions({
    super.key,
    required this.onMessagePressed,
    this.onAddFriend,
    this.onUnfriend,
    this.onAcceptRequest,
    this.onCancelRequest,
    this.friendStatus = FriendStatus.notFriend,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Nút nhắn tin
        Expanded(
          child: _buildButton(
            icon: Icons.chat_bubble_outline,
            label: "Nhắn tin",
            bgColor: theme.primaryColor,
            fgColor: Colors.white,
            onPressed: onMessagePressed,
            isLoading: false,
          ),
        ),
        SizedBox(width: 12.w),
        // Nút kết bạn
        Expanded(
          child: _buildFriendButton(),
        ),
      ],
    );
  }

  Widget _buildFriendButton() {
    String label = "";
    IconData icon;
    Color bgColor;
    Color fgColor;
    VoidCallback? callback;

    switch (friendStatus) {
      case FriendStatus.notFriend:
        label = "Kết bạn";
        icon = Icons.person_add;
        bgColor = Colors.blue;
        fgColor = Colors.white;
        callback = isLoading ? null : onAddFriend;
        break;
      case FriendStatus.requestSent:
        label = "Đã gửi";
        icon = Icons.person_add_alt_1;
        bgColor = Colors.orange;
        fgColor = Colors.white;
        callback = isLoading ? null : onCancelRequest;
        break;
      case FriendStatus.requestReceived:
        label = "Chấp nhận";
        icon = Icons.check_circle;
        bgColor = Colors.green;
        fgColor = Colors.white;
        callback = isLoading ? null : onAcceptRequest;
        break;
      case FriendStatus.friend:
        label = "Bạn bè";
        icon = Icons.person;
        bgColor = Colors.blue;
        fgColor = Colors.white;
        callback = isLoading ? null : onUnfriend;
        break;
    }

    return _buildButton(
      icon: icon,
      label: label,
      bgColor: bgColor,
      fgColor: fgColor,
      onPressed: callback ?? () {},
      isLoading: isLoading,
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color fgColor,
    required VoidCallback onPressed,
    bool isLoading = false,
  }) {
    return Container(
      height: 48.h,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            spreadRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(12.r),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 20.w,
                    height: 20.w,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(fgColor),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 20.sp, color: fgColor),
                      SizedBox(width: 8.w),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                          color: fgColor,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
