import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../config/utils.dart';

Future<bool?> showDeleteOrLogoutDialog({
  required String label, required String content,
  required BuildContext context, bool logout = false}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        backgroundColor: context.colorScheme.surface,
        title: !logout ? Text(label, textAlign: TextAlign.center, style: context.textTheme.headlineMedium?.copyWith(fontSize: 15),)
            : Text(label, textAlign: TextAlign.center, style: context.textTheme.headlineMedium,),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(content, textAlign: TextAlign.center, style: context.textTheme.bodySmall,),
            verticalSpace(18.h),
            Row(
              spacing: 10.w,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                      backgroundColor: context.colorScheme.secondaryContainer,
                      elevation: 0
                    ),
                    child: Text(!logout ? 'Cancel' : 'No', style: context.textTheme.bodyMedium,),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                    ),
                    child: Text(!logout ? 'Delete' : 'Yes', style: context.textTheme.bodyMedium?.copyWith(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}