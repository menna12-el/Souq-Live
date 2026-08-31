import 'package:flutter/material.dart';
import 'package:souq_live_app/core/theme/app_colors.dart';
import 'package:souq_live_app/core/theme/app_dimensions.dart';
import 'package:souq_live_app/core/utils/money.dart';
import 'package:souq_live_app/core/utils/date_utils.dart';
import 'package:souq_live_app/domain/entities/sale.dart';
import 'package:share_plus/share_plus.dart';

class ReceiptDialog extends StatelessWidget {
  final Sale sale;
  const ReceiptDialog({super.key, required this.sale});

  String _generateReceiptText(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final lang = Localizations.localeOf(context).languageCode;
    final buffer = StringBuffer();

    buffer.writeln('================================');
    buffer.writeln(isAr ? '           سوق لايف           ' : '          SOUQ LIVE             ');
    buffer.writeln('================================');
    buffer.writeln('${isAr ? "رقم الفاتورة" : "Invoice"}: ${sale.id}');
    buffer.writeln('${isAr ? "التاريخ" : "Date"}: ${AppDateUtils.formatDateTime(sale.createdAt)}');
    buffer.writeln('${isAr ? "الكاشير" : "Cashier"}: ${sale.cashierId}');
    buffer.writeln('${isAr ? "طريقة الدفع" : "Payment"}: ${sale.paymentMethod.toUpperCase()}');
    buffer.writeln('--------------------------------');

    for (final item in sale.items) {
      final name = item.nameSnapshot.padRight(18).substring(0, item.nameSnapshot.length.clamp(0, 18));
      final qty = Money.formatQuantity(item.qty, locale: lang).padLeft(3);
      final price = Money.formatEGP(item.unitPrice, locale: lang).padLeft(10);
      buffer.writeln('$name $qty x $price');
    }

    buffer.writeln('--------------------------------');
    if (sale.discount > 0) {
      buffer.writeln('${isAr ? "المجموع" : "Subtotal"}:       ${Money.formatEGP(sale.total + sale.discount, locale: lang)}');
      buffer.writeln('${isAr ? "الخصم" : "Discount"}:      -${Money.formatEGP(sale.discount, locale: lang)}');
    }
    buffer.writeln('${isAr ? "الإجمالي" : "TOTAL"}:          ${Money.formatEGP(sale.total, locale: lang)}');
    buffer.writeln('================================');
    buffer.writeln(isAr ? '       شكراً لتسوقكم معنا!       ' : '    Thank you for shopping!     ');
    buffer.writeln('================================');

    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.receipt_long, color: AppColors.primary),
          const SizedBox(width: AppDimensions.sm),
          Text(isAr ? 'فاتورة بيع' : 'Sale Receipt'),
        ],
      ),
      content: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.md),
          decoration: BoxDecoration(
            color: AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(color: AppColors.divider),
          ),
          child: Text(
            _generateReceiptText(context),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              height: 1.4,
              color: Colors.black,
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(isAr ? 'إغلاق' : 'Close'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            Share.share(_generateReceiptText(context), subject: isAr ? 'فاتورة سوق لايف' : 'Souq Live Receipt');
          },
          icon: const Icon(Icons.share),
          label: Text(isAr ? 'مشاركة الفاتورة' : 'Share Receipt'),
        ),
      ],
    );
  }
}
