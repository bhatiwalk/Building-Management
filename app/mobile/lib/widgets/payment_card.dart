import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api_config.dart';
import '../core/api_exception.dart';
import '../core/app_session.dart';
import '../core/app_theme.dart';
import '../core/format.dart';
import '../core/guard.dart';
import '../models/tenant_summary.dart';

class PaymentCard extends StatefulWidget {
  const PaymentCard({
    super.key,
    required this.rent,
    this.paymentQrUrl,
    required this.onPaid,
  });

  final RentStatus rent;
  final String? paymentQrUrl;
  final VoidCallback onPaid;

  @override
  State<PaymentCard> createState() => _PaymentCardState();
}

class _PaymentCardState extends State<PaymentCard> {
  static const String _method = 'UPI';
  static const String _demoQrAsset = 'assets/qr/demo-rent-qr.png';
  Uint8List? _bytes;
  String _contentType = 'image/png';
  String? _fileName;
  bool _busy = false;
  String? _message;
  bool _done = false;

  String? get _qrPath => widget.paymentQrUrl ?? widget.rent.paymentQrUrl;

  String _fullImageUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = ApiConfig.baseUrl;
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }

  Future<void> _pick() async {
    // Resize + compress to JPEG. A full-size phone screenshot can be
    // several MB, which the server rejects; this keeps it well under.
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _bytes = bytes;
      _fileName = picked.name;
      _contentType = picked.mimeType ?? 'image/png';
      _message = null;
    });
  }

  Future<void> _submit() async {
    if (_bytes == null) {
      setState(() => _message = 'Choose a payment screenshot first.');
      return;
    }
    final token = await requireToken(context);
    if (token == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await AppSession.api.postImage(
        '/api/tenant/rent/${widget.rent.period}/pay',
        bytes: _bytes!,
        contentType: _contentType,
        method: _method,
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _done = true;
        _message = 'Payment submitted. Thank you.';
      });
      widget.onPaid();
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        goToLogin(context);
        return;
      }
      setState(() {
        _busy = false;
        _message = error.message;
      });
    }
  }

  Widget _qrImage({double size = 200}) {
    final path = _qrPath;
    if (path != null && path.isNotEmpty) {
      return Image.network(
        _fullImageUrl(path),
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Image.asset(
          _demoQrAsset,
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
      );
    }
    return Image.asset(
      _demoQrAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }

  /// The payment QR stays visible even after paying, so the next
  /// month's rent can be paid any time.
  Widget _alwaysQr() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 16),
        Text(
          widget.rent.paymentQrLabel != null
              ? 'PAYMENT QR (UPI) - ${widget.rent.paymentQrLabel}'
              : 'PAYMENT QR (UPI)',
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: InkWell(onTap: _openQr, child: _qrImage(size: 140)),
        ),
        const SizedBox(height: 6),
        const Center(
          child: Text(
            'Scan to pay next month\'s rent. Tap the QR to open it.',
            style: TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ),
      ],
    );
  }

  void _openScreenshot() {
    final path = widget.rent.screenshotUrl;
    if (path == null || path.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Payment screenshot',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Image.network(
                _fullImageUrl(path),
                width: 320,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    const Text('Screenshot is not available.'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openQr() {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Scan to pay',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _qrImage(size: 280),
              const SizedBox(height: 8),
              Text('Pay ${money(widget.rent.amount)}'),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.rent.isPaid) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: AppColors.greenInk,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Rent collected successfully',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${money(widget.rent.amount)} · ${widget.rent.month}'
              '${widget.rent.paidDate != null ? ' · Paid on ${shortDate(widget.rent.paidDate)}' : ''}'
              '${widget.rent.method != null && widget.rent.method!.isNotEmpty ? ' · ${widget.rent.method}' : ''}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            if (widget.rent.screenshotUrl != null &&
                widget.rent.screenshotUrl!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              InkWell(
                onTap: () => _openScreenshot(),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _fullImageUrl(widget.rent.screenshotUrl!),
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Text('Screenshot is not available.'),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your payment screenshot. Tap to open it.',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
            _alwaysQr(),
          ],
        ),
      );
    }

    if (widget.rent.isAwaitingApproval) {
      final sent = widget.rent.submittedAt;
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(
                  Icons.hourglass_top_rounded,
                  size: 18,
                  color: AppColors.amberInk,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Payment submitted',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${money(widget.rent.amount)} · ${widget.rent.month}'
              '${sent != null && sent.isNotEmpty ? ' · Sent on ${shortDate(sent)}' : ''}'
              '${widget.rent.method != null && widget.rent.method!.isNotEmpty ? ' · ${widget.rent.method}' : ''}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            const Text(
              'Waiting for the building office to approve your payment. '
              'Your rent will show as collected after approval.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            if (widget.rent.screenshotUrl != null &&
                widget.rent.screenshotUrl!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              InkWell(
                onTap: () => _openScreenshot(),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _fullImageUrl(widget.rent.screenshotUrl!),
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Text('Screenshot is not available.'),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your payment screenshot. Tap to open it.',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ],
            _alwaysQr(),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Pay rent',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${money(widget.rent.amount)} · ${widget.rent.month}',
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.navy2, width: 1.8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.qr_code_2_rounded,
                      size: 18,
                      color: AppColors.navy,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'UPI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                widget.rent.paymentQrLabel ?? 'UPI QR',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: InkWell(onTap: _openQr, child: _qrImage(size: 200)),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'Tap the QR to open it. Scan and pay.',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'PAYMENT SCREENSHOT',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (_bytes != null)
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _bytes!,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          if (_fileName != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _fileName!,
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy || _done ? null : _pick,
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(
                    _bytes == null ? 'Choose screenshot' : 'Change screenshot',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _busy || _done ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Submit'),
                ),
              ),
            ],
          ),
          if (_message != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _message!,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _done ? AppColors.greenInk : AppColors.roseInk,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
