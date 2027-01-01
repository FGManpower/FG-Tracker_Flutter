import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shared reactive widget that displays a user's name following WhatsApp
/// priority (saved phone contact > DB name > formatted mobile number)
/// and automatically rebuilds when device contacts load or change.
class ResolvedContactNameText extends StatelessWidget {
  final String? phone;
  final String? countryCode;
  final String? dbName;
  final String fallback;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  const ResolvedContactNameText({
    super.key,
    this.phone,
    this.countryCode,
    this.dbName,
    this.fallback = '',
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ContactNameResolver.instance.version.value;
      final resolved = ContactNameResolver.instance.resolve(
        phone: phone,
        countryCode: countryCode,
        dbName: dbName,
        fallback: fallback,
      );
      return Text(
        resolved,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      );
    });
  }
}
