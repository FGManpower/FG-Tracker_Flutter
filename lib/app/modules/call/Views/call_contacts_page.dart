import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/call/Views/call_contacts_tab.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class CallContactsPage extends StatelessWidget {
  const CallContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F7FB),
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            AppBackButton(onTap: () => Get.back()),
            SizedBox(width: 12.w),
            Text(
              'Contacts',
              style: TextStyle(
                fontSize: 19.sp,
                fontFamily: FontFamily.interBold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
      body: const CallContactsTab(),
    );
  }
}
