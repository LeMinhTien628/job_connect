import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:job_connect/config/constant/app_colors.dart';
import 'package:job_connect/config/utils/image_url.dart';
import 'package:job_connect/config/utils/snackbar_app.dart';
import 'package:job_connect/features/profile/model/candidate_info_model.dart';
import 'package:job_connect/features/profile/model/user_model.dart';
import 'package:job_connect/features/profile/service/candidate_info_service.dart';
import 'package:job_connect/features/profile/service/user_service.dart';
import '../../../../model/save_candidate_model.dart';
import '../../../services/resum_skill_service.dart';
import '../../../services/save_candidate_service.dart';
import '../../candidate/screens/detail_candidate_of_hr.dart';
import 'hr_saved_candidates_screen.dart'; 

class HrSearchScreen extends StatefulWidget {
  final String recruiterId;
  const HrSearchScreen({
    super.key,
    required this.recruiterId,
  });

  @override
  State<HrSearchScreen> createState() => _HrSearchScreenState();
}

class _HrSearchScreenState extends State<HrSearchScreen> {
  // Controller của thanh tìm kiếm
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  // Khởi tạo các service
  final CandidateInfoService candidateInfoService = CandidateInfoService();
  final UserService accountService = UserService();
  final ResumeSkillService resumeSkillService = ResumeSkillService();
  final SaveCandidateService saveCandidateService = SaveCandidateService();

  // Loading states
  bool _isLoadingCandidates = false;
  bool _isLoadingSkills = false;

  // Các tùy chọn lọc
  List<String> locations = [
    'Tất cả địa điểm', 'An Giang', 'Bà Rịa - Vũng Tàu', 'Bạc Liêu', 'Bắc Giang', 'Bắc Kạn', 'Bắc Ninh',
    'Bến Tre', 'Bình Dương', 'Bình Định', 'Bình Phước', 'Bình Thuận', 'Cà Mau', 'Cao Bằng',
    'Cần Thơ', 'Đà Nẵng', 'Đắk Lắk', 'Đắk Nông', 'Điện Biên', 'Đồng Nai', 'Đồng Tháp',
    'Gia Lai', 'Hà Giang', 'Hà Nam', 'Hà Nội', 'Hà Tĩnh', 'Hải Dương', 'Hải Phòng',
    'Hậu Giang', 'Hòa Bình', 'Hưng Yên', 'Khánh Hòa', 'Kiên Giang', 'Kon Tum', 'Lai Châu',
    'Lâm Đồng', 'Lạng Sơn', 'Lào Cai', 'Long An', 'Nam Định', 'Nghệ An', 'Ninh Bình',
    'Ninh Thuận', 'Phú Thọ', 'Phú Yên', 'Quảng Bình', 'Quảng Nam', 'Quảng Ngãi', 'Quảng Ninh',
    'Quảng Trị', 'Sóc Trăng', 'Sơn La', 'Tây Ninh', 'Thái Bình', 'Thái Nguyên', 'Thanh Hóa',
    'Thừa Thiên Huế', 'Tiền Giang', 'Hồ Chí Minh', 'Trà Vinh', 'Tuyên Quang', 'Vĩnh Long', 'Vĩnh Phúc',
    'Yên Bái',
  ];

  List<String> experiences = ['Tất cả kinh nghiệm', 'Dưới 1 năm', '1-3 năm', 'Trên 3 năm'];
  List<String> skills = ['Tất cả kỹ năng'];
  List<String> sortOptions = ['Tất cả', 'Mới nhất', 'Phù hợp nhất', 'Kinh nghiệm nhiều nhất'];

  // Biến lưu các lựa chọn lọc chính
  String selectedLocation = '';  
  String selectedExperience = ''; 
  String selectedSkill = ''; 
  String selectedSort = ''; 

  List<CandidateInfoModel> originalCandidates = [];
  List<CandidateInfoModel> filteredCandidates = [];
  Map<String, UserModel> accountsMap = {};
  List<CandidateInfoModel> savedCandidates = [];
  List<SaveCandidateModel> savedCandidatesList = [];
  List<String> savedCandidateIds = [];
  bool isAdvancedFilterVisible = false;

  @override
  void initState() {
    super.initState();
    // Khởi tạo các giá trị lọc mặc định
    selectedLocation = locations.isNotEmpty ? locations.first : 'Tất cả địa điểm';
    selectedExperience = experiences.isNotEmpty ? experiences.first : 'Tất cả kinh nghiệm';
    selectedSkill = skills.isNotEmpty ? skills.first : 'Tất cả kỹ năng';
    selectedSort = sortOptions.isNotEmpty ? sortOptions.first : 'Tất cả';
    // Tải danh sách kỹ năng
    loadSkills();
    // Tải danh sách ứng viên và thông tin tài khoản
    loadCandidates().then((_) {
      _filterCandidates();
      _loadSavedIds();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // Hàm lấy tỉnh từ chuỗi địa chỉ
  String getProvince(String address) {
    if (address.isEmpty) return '';
    final parts = address.split(',');
    return parts.isNotEmpty ? parts.last.trim() : '';
  }

  // Hàm tải danh sách kỹ năng
  Future<void> loadSkills({bool forceReload = false}) async {
    // Không reload nếu đã có dữ liệu và không bắt buộc reload
    if (!forceReload && skills.length > 1) {
      return;
    }
    if (_isLoadingSkills) return;
    setState(() => _isLoadingSkills = true);
    try {
      final fetchedSkills = await resumeSkillService.getAllResumeSkills();
      final List<String> skillNames = fetchedSkills.map((rs) => rs.skill).toList();
      skillNames.insert(0, 'Tất cả kỹ năng'); // Thêm "Tất cả kỹ năng"
      if (mounted) {
        setState(() {
          skills = skillNames;
          _isLoadingSkills = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingSkills = false);
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Lỗi khi tải dữ liệu: $e',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  // Hàm tải danh sách ứng viên kèm thông tin tài khoản
  Future<void> loadCandidates({bool forceReload = false}) async {
    // Không reload nếu đã có dữ liệu và không bắt buộc reload
    if (!forceReload && originalCandidates.isNotEmpty && accountsMap.isNotEmpty) {
      return;
    }
    if (_isLoadingCandidates) return;
    setState(() => _isLoadingCandidates = true);
    try {
      final candidates = await candidateInfoService.getAllCandidates();
      final Map<String, UserModel> tempAccountsMap = {};

      // Tối ưu: Load accounts song song thay vì tuần tự
      final futures = candidates.map((candidate) async {
        try {
          final account = await accountService.getUserById(id: candidate.idUser);
          return <String, UserModel?>{candidate.idUser: account};
        } catch (e) {
          // Nếu lỗi khi load account, trả về null
          debugPrint('Lỗi khi load account cho ${candidate.idUser}: $e');
          return <String, UserModel?>{candidate.idUser: null};
        }
      }).toList();

      // Chờ tất cả các futures hoàn thành
      final results = await Future.wait(futures);
      for (var map in results) {
        map.forEach((key, value) {
          if (value != null) {
            tempAccountsMap[key] = value;
          }
        });
      }

      if (mounted) {
        setState(() {
          originalCandidates = candidates;
          filteredCandidates = List.from(candidates);
          accountsMap = tempAccountsMap;
          _isLoadingCandidates = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingCandidates = false);
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Lỗi khi tải dữ liệu: $e',
          backgroundColor: BackgroundColors.backgroundErrorPrimary,
        );
      }
    }
  }

  // Hàm tải danh sách đã lưu
  Future<void> _loadSavedIds() async {
    try {
      final list = await saveCandidateService.getSavedCandidates(recruiterId: widget.recruiterId);
      setState(() {
        savedCandidateIds = list.map((s) => s.idUserCandidate).toList();
      });
    } catch (e) {
      // ignore: use_build_context_synchronously
      SnackbarApp.show(
        context,
        title: 'Thông báo',
        message: 'Lỗi khi tải danh sách đã lưu: $e',
        backgroundColor: BackgroundColors.backgroundErrorPrimary,
      );
    }
  }

  // Hàm kiểm tra xem ứng viên đã được lưu chưa
  bool isCandidateSaved(String idUser) => savedCandidateIds.contains(idUser);

  // Hàm lưu/bỏ lưu ứng viên
  void toggleSaveCandidate(CandidateInfoModel c) async {
    final id = c.idUser;
    final name = accountsMap[id]?.userName ?? 'Ứng viên';
    try {
      if (isCandidateSaved(id)) {
        // Nếu đã lưu -> bỏ lưu
        await saveCandidateService.deleteCandidate(recruiterId: widget.recruiterId,candidateId: id);
        setState(() => savedCandidateIds.remove(id));
        // ignore: use_build_context_synchronously
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Đã bỏ lưu $name',
          backgroundColor: BackgroundColors.backgroundSuccessPrimary,
        );
      } else {
        // Nếu chưa lưu -> lưu
        final item = SaveCandidateModel(
          idUserRecruiter: widget.recruiterId,
          idUserCandidate: id,
          savedAt: DateTime.now(),
          note: 'Ứng viên tiềm năng',
        );
        await saveCandidateService.saveCandidate(data: item);
        setState(() => savedCandidateIds.add(id));
        // ignore: use_build_context_synchronously
        SnackbarApp.show(
          context,
          title: 'Thông báo',
          message: 'Đã lưu $name',
          backgroundColor: BackgroundColors.backgroundSuccessPrimary,
        );
      }
    } catch (e) {
      // ignore: use_build_context_synchronously
      SnackbarApp.show(
        context,
        title: 'Thông báo',
        message: 'Lỗi khi lưu/bỏ lưu: $e',
        backgroundColor: BackgroundColors.backgroundErrorPrimary,
      );
    }
  }

  // Hàm lọc ứng viên dựa theo các tiêu chí
  void _filterCandidates() {
    setState(() {
      filteredCandidates = originalCandidates.where((candidate) {
        final account = accountsMap[candidate.idUser];
        if (account == null) return false; // Bỏ qua nếu không có thông tin Account

        // Lọc theo từ khóa tìm kiếm
        final keyword = _searchController.text.toLowerCase();
        final nameMatch = account.userName.toLowerCase().contains(keyword);
        final skillMatch = candidate.skills?.toLowerCase().contains(keyword) ?? false;
        final positionMatch = candidate.workPosition?.toLowerCase().contains(keyword) ?? false;

        // Lọc theo địa điểm
        bool locationMatch = selectedLocation == 'Tất cả địa điểm';
        if (!locationMatch && account.address != null) {
          final province = getProvince(account.address!);
          locationMatch = province == selectedLocation;
        }

        // Lọc theo kinh nghiệm
        bool experienceMatch = selectedExperience == 'Tất cả kinh nghiệm';
        if (!experienceMatch && candidate.experienceYears != null) {
          if (selectedExperience == 'Dưới 1 năm') {
            experienceMatch = candidate.experienceYears! < 1;
          } else if (selectedExperience == '1-3 năm') {
            experienceMatch = candidate.experienceYears! >= 1 && candidate.experienceYears! <= 3;
          } else if (selectedExperience == 'Trên 3 năm') {
            experienceMatch = candidate.experienceYears! > 3;
          }
        }

        // Lọc theo kỹ năng
        bool skillMatchFilter = selectedSkill == 'Tất cả kỹ năng';
        if (!skillMatchFilter && candidate.skills != null) {
          skillMatchFilter = candidate.skills!.toLowerCase().contains(selectedSkill.toLowerCase());
        }

        return (nameMatch || skillMatch || positionMatch) &&
               locationMatch &&
               experienceMatch &&
               skillMatchFilter;
      }).toList();

      // Sắp xếp kết quả dựa theo lựa chọn sắp xếp
      if (selectedSort == 'Mới nhất') {
        // Giả định danh sách đã sắp xếp theo thời gian
      } else if (selectedSort == 'Kinh nghiệm nhiều nhất') {
        filteredCandidates.sort((a, b) {
          final expA = a.experienceYears ?? 0;
          final expB = b.experienceYears ?? 0;
          return expB.compareTo(expA);
        });
      } else if (selectedSort == 'Phù hợp nhất') {
        filteredCandidates.sort((a, b) {
          final ratingA = a.ratingScore ?? 0.0;
          final ratingB = b.ratingScore ?? 0.0;
          return ratingB.compareTo(ratingA);
        });
      }
    });
  }

  // Hàm hiển thị BottomSheet sắp xếp
  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) {
        return Container(
          padding: EdgeInsets.symmetric(vertical: 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 16.h),
                child: Text(
                  'Sắp xếp theo',
                  style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
                ),
              ),
              ...sortOptions.map((option) {
                return ListTile(
                  leading: Radio<String>(
                    value: option,
                    groupValue: selectedSort,
                    activeColor: Theme.of(context).primaryColor,
                    onChanged: (value) {
                      setState(() {
                        selectedSort = value!;
                        _filterCandidates();
                      });
                      context.pop();
                    },
                  ),
                  title: Text(option),
                  onTap: () {
                    setState(() {
                      selectedSort = option;
                      _filterCandidates();
                    });
                    context.pop();
                  },
                );
              // ignore: unnecessary_to_list_in_spreads
              }).toList(),
            ],
          ),
        );
      },
    );
  }

  // Hàm hiển thị BottomSheet bộ lọc nâng cao
  void _showAdvancedFilterDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.all(20.w),
              height: MediaQuery.of(context).size.height * 0.7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Bộ lọc nâng cao',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, size: 24.sp),
                        onPressed: () => context.pop(),
                      ),
                    ],
                  ),
                  Divider(height: 1.h),
                  Expanded(
                    child: ListView(
                      children: [
                        Text(
                          'Địa điểm',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: locations.map((location) {
                            return FilterChip(
                              label: Text(location, style: TextStyle(fontSize: 13.sp)),
                              selected: selectedLocation == location,
                              onSelected: (selected) {
                                setState(() {
                                  selectedLocation = location;
                                });
                              },
                              // ignore: deprecated_member_use
                              selectedColor: Colors.blue.withValues(alpha:0.2),
                              checkmarkColor: Colors.blue,
                            );
                          }).toList(),
                        ),
                        SizedBox(height: 20.h),
                        Text(
                          'Kinh nghiệm',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: experiences.map((experience) {
                            return FilterChip(
                              label: Text(experience, style: TextStyle(fontSize: 13.sp)),
                              selected: selectedExperience == experience,
                              onSelected: (selected) {
                                setState(() {
                                  selectedExperience = experience;
                                });
                              },
                              // ignore: deprecated_member_use
                              selectedColor: Colors.blue.withValues(alpha:0.2),
                              checkmarkColor: Colors.blue,
                            );
                          }).toList(),
                        ),
                        SizedBox(height: 20.h),
                        Text(
                          'Kỹ năng',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: skills.map((skill) {
                            return FilterChip(
                              label: Text(skill, style: TextStyle(fontSize: 13.sp)),
                              selected: selectedSkill == skill,
                              onSelected: (selected) {
                                setState(() {
                                  selectedSkill = skill;
                                });
                              },
                              // ignore: deprecated_member_use
                              selectedColor: Colors.blue.withValues(alpha:0.2),
                              checkmarkColor: Colors.blue,
                            );
                          }).toList(),
                        ),
                        SizedBox(height: 20.h),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 16.h,
                                  ),
                                  side: BorderSide(
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                                child: Text('Đặt lại', style: TextStyle(fontSize: 14.sp)),
                                onPressed: () {
                                  setState(() {
                                    selectedLocation = 'Tất cả địa điểm';
                                    selectedExperience = 'Tất cả kinh nghiệm';
                                    selectedSkill = 'Tất cả kỹ năng';
                                  });
                                },
                              ),
                            ),
                            SizedBox(width: 16.w),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 16.h,
                                  ),
                                  backgroundColor: Theme.of(context).primaryColor,
                                ),
                                child: Text(
                                  'Áp dụng',
                                  style: TextStyle(color: Colors.white, fontSize: 14.sp),
                                ),
                                onPressed: () {
                                  _filterCandidates();
                                  context.pop();
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      // Thanh AppBar
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(), icon: Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20.sp)),
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text(
          'Tìm kiếm ứng viên',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 22.sp),
        ),
        actions: [
          // Icon thông báo (có thể bật nếu cần)
//          IconButton(
//            icon: const Icon(Icons.notifications_outlined, color: Colors.blue),
//            onPressed: () {},
//          ),
          // Icon danh sách ứng viên đã lưu
          IconButton(
            icon:  Icon(Icons.bookmark_outline, color: Colors.blue, size: 22.sp),
            onPressed: () {
              // Điều hướng sang trang danh sách ứng viên đã lưu
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (context)=> 
                  HrSavedCandidatesScreen(
                    savedCandidateIds: savedCandidateIds, 
                    recruiterId: widget.recruiterId,
                ))
              );
            },
          ),
        ],
      ),
      
      // Bọc toàn bộ thân giao diện trong RefreshIndicator để kéo xuống reload dữ liệu
      body: RefreshIndicator(
        onRefresh: () async {
          await loadCandidates();
          _filterCandidates();
        },
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: EdgeInsets.all(16.w),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12.r),
                      boxShadow: [
                        BoxShadow(
                          // ignore: deprecated_member_use
                          color: Colors.grey.withValues(alpha:0.2),
                          spreadRadius: 1,
                          blurRadius: 4,
                          offset: Offset(0, 2.h),
                        ),
                      ],
                    ),
                    // Thanh tìm kiếm
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        // Debounce: Hủy timer cũ nếu có
                        _debounceTimer?.cancel();
                        // Tạo timer mới với delay 500ms
                        _debounceTimer = Timer(const Duration(milliseconds: 500), () {
                          _filterCandidates();
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Tìm kiếm theo tên, vị trí, kỹ năng...',
                        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14.sp),
                        prefixIcon: Icon(Icons.search, color: Colors.blue, size: 20.sp),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.clear, color: Colors.grey, size: 20.sp),
                                onPressed: () {
                                  _searchController.clear();
                                  _debounceTimer?.cancel();
                                  _filterCandidates();
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 15.h),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Bộ lọc (địa điểm, kinh nghiệm, kỹ năng)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          Icons.location_on_outlined,
                          'Địa điểm',
                          selectedLocation,
                          locations,
                        ),
                        const SizedBox(width: 12),
                        _buildFilterChip(
                          Icons.work_outline,
                          'Kinh nghiệm',
                          selectedExperience,
                          experiences,
                        ),
                        const SizedBox(width: 12),
                        _buildFilterChip(
                          Icons.code,
                          'Kỹ năng',
                          selectedSkill,
                          skills,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Hiển thị số lượng ứng viên được tìm thấy
                  Text(
                    'Tổng: ${filteredCandidates.length} ứng viên',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Colors.black54,
                      fontSize: 14.sp,
                    ),
                  ),
                  SizedBox(width: 32.w),
                  // Nút sắp xếp (sort)
                  GestureDetector(
                    onTap: _showSortOptions,
                    child: Row(
                      children: [
                        Icon(Icons.sort, color: Colors.black54, size: 20.sp),
                        SizedBox(width: 16.w),
                        SizedBox(
                          width: 110.w,
                          child: Text(
                            selectedSort,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                              fontSize: 14.sp,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        Icon(Icons.arrow_drop_down, color: Colors.blue, size: 24.sp),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoadingCandidates
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            color: Theme.of(context).primaryColor,
                          ),
                          SizedBox(height: 16.h),
                          Text(
                            'Đang tải dữ liệu...',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14.sp,
                            ),
                          ),
                        ],
                      ),
                    )
                  : filteredCandidates.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 64.sp,
                                color: Colors.grey[400],
                              ),
                              SizedBox(height: 16.h),
                              Text(
                                'Không tìm thấy ứng viên phù hợp',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14.sp,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              TextButton(
                                onPressed: () {
                                  _debounceTimer?.cancel();
                                  setState(() {
                                    _searchController.clear();
                                    selectedLocation = 'Tất cả địa điểm';
                                    selectedExperience = 'Tất cả kinh nghiệm';
                                    selectedSkill = 'Tất cả kỹ năng';
                                    _filterCandidates();
                                  });
                                },
                                child: Text(
                                  'Xóa bộ lọc',
                                  style: TextStyle(fontSize: 14.sp),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.all(16.w),
                          itemCount: filteredCandidates.length,
                          itemBuilder: (context, index) {
                            final candidate = filteredCandidates[index];
                            final account = accountsMap[candidate.idUser];
                            return _buildCandidateCard(candidate, account);
                          },
                        ),
            ),
          ],
        ),
      ),
      // floatingActionButton: FloatingActionButton.extended(
      //   backgroundColor: Colors.white,
      //   icon: const Icon(Icons.filter_list),
      //   label: const Text(''),
      //   onPressed: _showAdvancedFilterDialog,
      // ),
    );
  }

  // Hàm xây dựng các FilterChip
  Widget _buildFilterChip(IconData icon, String label, String selectedValue, List<String> items) {
    int item = 6; // số lượng phần tử hiển thị trong dropdown
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        // ignore: deprecated_member_use
        border: Border.all(color: Colors.blue.withValues(alpha:0.3), width: 1),
        borderRadius: BorderRadius.circular(25.r),
        color: selectedValue != items[0]
            // ignore: deprecated_member_use
            ? Colors.blue.withValues(alpha:0.1)
            : Colors.transparent,
      ),
      child: Builder(
        builder: (ctx) {
          return GestureDetector(
            onTap: () async {
              final renderBox = ctx.findRenderObject() as RenderBox;
              final offset = renderBox.localToGlobal(Offset.zero);
              final chipSize = renderBox.size;
              final screenSize = MediaQuery.of(ctx).size;
              final menuTop = offset.dy + chipSize.height + 20.h;

              final newValue = await showMenu<String>(
                context: ctx,
                position: RelativeRect.fromLTRB(
                  offset.dx - 6.w, // left
                  menuTop - 6.h,   // top
                  screenSize.width - (offset.dx + chipSize.width), // right
                  screenSize.height - menuTop, // bottom
                ),
                items: items
                    .map((item) => PopupMenuItem<String>(
                          value: item,
                          child: Text(item, style: TextStyle(fontSize: 14.sp)),
                        ))
                    .toList(),
                constraints: BoxConstraints(maxHeight: 48.h * item),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              );

              if (newValue != null) {
                setState(() {
                  if (label == 'Địa điểm') {
                    selectedLocation = newValue;
                  } 
                  else if (label == 'Kinh nghiệm') {selectedExperience = newValue;}
                  else if (label == 'Kỹ năng') {selectedSkill = newValue;}
                  _filterCandidates();
                });
              }
            },
            behavior: HitTestBehavior.translucent,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18.sp, color: Colors.blue),
                SizedBox(width: 4.w),
                Text(
                  items.contains(selectedValue) ? selectedValue : label,
                  style: TextStyle(
                    fontSize: 15.sp,
                    color: selectedValue != items[0]
                        ? Colors.blue[800]
                        : Colors.black54,
                  ),
                ),
                Icon(Icons.arrow_drop_down, size: 24.sp, color: Colors.blue),
              ],
            ),
          );
        },
      ),
    );
  }

  // Hàm xây dựng thẻ ứng viên
  Widget _buildCandidateCard(CandidateInfoModel candidate, UserModel? account) {
    if (account == null) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.grey.withValues(alpha:0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: Offset(0, 3.h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 32.r,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: ImageUtils.getImageProvider(account.avatarUrl),
                        ),
                        if (account.accountStatus == 'active')
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 12.w,
                              height: 12.h,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                account.userName,
                                style: TextStyle(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                    size: 18.sp,
                                  ),
                                  SizedBox(width: 2.w),
                                  Text(
                                    candidate.ratingScore?.toStringAsFixed(1) ?? '0.0',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Text(
                            candidate.workPosition ?? 'Chưa xác định',
                            style: TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                              fontSize: 15.sp,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                size: 16.sp,
                                color: Colors.grey[600],
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                getProvince(account.address ?? '') == ''
                                    ? '---'
                                    : getProvince(account.address!),
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14.sp,
                                ),
                              ),
                              SizedBox(width: 16.w),
                              Icon(
                                Icons.work,
                                size: 16.sp,
                                color: Colors.grey[600],
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                candidate.experienceYears != null
                                    ? '${candidate.experienceYears} năm'
                                    : 'Chưa có',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14.sp,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: (candidate.skills?.split(',') ?? []).isNotEmpty
                      ? candidate.skills!.split(',').map((skill) {
                          return Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              // ignore: deprecated_member_use
                              color: Colors.blue.withValues(alpha:0.1),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              skill.trim(),
                              style: TextStyle(
                                color: Colors.blue,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList()
                      : [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.withValues(alpha:0.1),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              'Chưa có kỹ năng',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 12.h),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(16.r),
                bottomRight: Radius.circular(16.r),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton.icon(
                  icon: Icon(
                    Icons.visibility_outlined,
                    size: 18.sp,
                    color: Colors.blue,
                  ),
                  label: Text(
                    'Xem hồ sơ',
                    style: TextStyle(color: Colors.blue, fontSize: 13.sp),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CandidateDetailScreen(
                          candidate: candidate,
                          account: account,
                        ),
                      ),
                    );
                  },
                ),
                TextButton.icon(
                  icon: Icon(
                    Icons.message_outlined,
                    size: 18.sp,
                    color: Colors.blue,
                  ),
                  label: Text(
                    'Liên hệ',
                    style: TextStyle(color: Colors.blue, fontSize: 13.sp),
                  ),
                  onPressed: (){},),
                TextButton.icon(
                  icon: Icon(
                    isCandidateSaved(candidate.idUser)
                        ? Icons.bookmark
                        : Icons.bookmark_outline,
                    size: 18.sp,
                    color: Colors.blue,
                  ),
                  label: Text(
                    isCandidateSaved(candidate.idUser) ? 'Đã lưu' : 'Lưu',
                    style: TextStyle(color: Colors.blue, fontSize: 13.sp),
                  ),
                  onPressed: () => toggleSaveCandidate(candidate),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}