import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';

class SocialDetailPostShimmer extends StatelessWidget {
  const SocialDetailPostShimmer({super.key});

  Widget _buildBox({double? width, double? height, double radius = 12}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius.r),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // PostItemHeader shimmer
                      Row(
                        children: [
                          // Avatar
                          _buildBox(width: 40.w, height: 40.w, radius: 40),
                          SizedBox(width: 12.w),
                          // Name and time
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildBox(width: 120.w, height: 14.h, radius: 8),
                                SizedBox(height: 6.h),
                                Row(
                                  children: [
                                    _buildBox(width: 80.w, height: 12.h, radius: 8),
                                    SizedBox(width: 8.w),
                                    _buildBox(width: 16.w, height: 16.w, radius: 8),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // Menu button
                          _buildBox(width: 24.w, height: 24.w, radius: 8),
                        ],
                      ),
                      SizedBox(height: 16.h),

                      // Content text shimmer
                      _buildBox(width: double.infinity, height: 14.h, radius: 8),
                      SizedBox(height: 8.h),
                      _buildBox(width: double.infinity, height: 14.h, radius: 8),
                      SizedBox(height: 8.h),
                      _buildBox(width: 250.w, height: 14.h, radius: 8),
                      SizedBox(height: 16.h),

                      // Image grid shimmer (2x2 grid)
                      Row(
                        children: [
                          Expanded(
                            child: _buildBox(width: double.infinity, height: 150.h, radius: 12),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: _buildBox(width: double.infinity, height: 150.h, radius: 12),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          Expanded(
                            child: _buildBox(width: double.infinity, height: 150.h, radius: 12),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: _buildBox(width: double.infinity, height: 150.h, radius: 12),
                          ),
                        ],
                      ),
                      SizedBox(height: 16.h),

                      // PostActionBar shimmer
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildBox(width: 60.w, height: 24.h, radius: 12),
                          _buildBox(width: 60.w, height: 24.h, radius: 12),
                          _buildBox(width: 60.w, height: 24.h, radius: 12),
                          _buildBox(width: 60.w, height: 24.h, radius: 12),
                        ],
                      ),
                      SizedBox(height: 24.h),

                      // Divider
                      Container(
                        width: double.infinity,
                        height: 1.h,
                        color: Colors.white,
                      ),
                      SizedBox(height: 16.h),

                      // Comment section title
                      _buildBox(width: 100.w, height: 16.h, radius: 8),
                      SizedBox(height: 16.h),
                    ],
                  ),
                ),
              ),

              // Comment list shimmer
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Comment avatar
                          _buildBox(width: 36.w, height: 36.w, radius: 36),
                          SizedBox(width: 12.w),
                          // Comment content
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _buildBox(width: 100.w, height: 12.h, radius: 8),
                                    SizedBox(width: 8.w),
                                    _buildBox(width: 60.w, height: 12.h, radius: 8),
                                  ],
                                ),
                                SizedBox(height: 6.h),
                                _buildBox(width: double.infinity, height: 14.h, radius: 8),
                                SizedBox(height: 4.h),
                                _buildBox(width: 200.w, height: 14.h, radius: 8),
                                SizedBox(height: 8.h),
                                // Comment actions
                                Row(
                                  children: [
                                    _buildBox(width: 40.w, height: 16.h, radius: 8),
                                    SizedBox(width: 16.w),
                                    _buildBox(width: 50.w, height: 16.h, radius: 8),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  childCount: 5, // Hiển thị 5 comment shimmer
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

