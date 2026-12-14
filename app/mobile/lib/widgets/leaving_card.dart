import 'package:material_ui/material_ui.dart';

import '../core/api_exception.dart';
import '../core/app_session.dart';
import '../core/app_theme.dart';
import '../core/format.dart';
import '../core/guard.dart';

class LeavingRequest {
  const LeavingRequest({
    required this.id,
    required this.leavingDate,
    required this.reason,
    required this.status,
    this.phone,
  });

  final String id;
  final String leavingDate;
  final String reason;
  final String status;
  final String? phone;

  factory LeavingRequest.fromJson(Map<String, dynamic> json) {
    return LeavingRequest(
      id: '${json['id'] ?? ''}',
      leavingDate: '${json['leavingDate'] ?? ''}',
      reason: '${json['reason'] ?? ''}',
      status: '${json['status'] ?? 'Pending'}',
      phone: json['phone'] as String?,
    );
  }
}

/// Card for a member who plans to leave the flat.
/// The member picks a leaving date and writes a reason.
/// The office checks the request in the admin panel.
class LeavingCard extends StatefulWidget {
  const LeavingCard({super.key, required this.flatNumber, this.existing, required this.phone});

  final String flatNumber;
  final LeavingRequest? existing;
  final String? phone;

  @override
  State<LeavingCard> createState() => _LeavingCardState();
}

class _LeavingCardState extends State<LeavingCard> {
  late final TextEditingController _reason;
  DateTime? _date;
  bool _busy = false;
  String? _message;
  LeavingRequest? _current;

  @override
  void initState() {
    super.initState();
    _current = widget.existing;
    _reason = TextEditingController(text: widget.existing?.reason ?? '');
    final raw = widget.existing?.leavingDate;
    if (raw != null && raw.length >= 10) {
      _date = DateTime.tryParse(raw.substring(0, 10));
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _isPending => _current?.status.toLowerCase() == 'pending';
  bool get _isApproved => _current?.status.toLowerCase() == 'approved';

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? first,
      firstDate: first,
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (_date == null) {
      setState(() => _message = 'Choose your leaving date.');
      return;
    }
    if (_reason.text.trim().length < 3) {
      setState(() => _message = 'Write a short reason.');
      return;
    }
    final token = await requireToken(context);
    if (token == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final data = await AppSession.api.post(
        '/api/tenant/leaving',
        token: token,
        body: <String, dynamic>{
          'leavingDate': _iso(_date!),
          'reason': _reason.text.trim(),
          'phone': widget.phone ?? '',
        },
      );
      if (!mounted) return;
      final leaving = (data['leaving'] as Map?)?.cast<String, dynamic>();
      setState(() {
        _busy = false;
        _message = 'Request sent to the office.';
        if (leaving != null) _current = LeavingRequest.fromJson(leaving);
      });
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

  Future<void> _cancel() async {
    final token = await requireToken(context);
    if (token == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final data = await AppSession.api.post('/api/tenant/leaving/cancel', token: token, body: const <String, dynamic>{});
      if (!mounted) return;
      final leaving = (data['leaving'] as Map?)?.cast<String, dynamic>();
      setState(() {
        _busy = false;
        _message = 'Request cancelled.';
        _current = leaving != null ? LeavingRequest.fromJson(leaving) : null;
        if (_current?.status.toLowerCase() == 'rejected') {
          _reason.clear();
          _date = null;
        }
      });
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

  @override
  Widget build(BuildContext context) {
    final statusText = _isApproved
        ? 'Approved by the office'
        : _isPending
            ? 'Pending with the office'
            : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.meeting_room_rounded, size: 18, color: AppColors.navy),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'LEAVING THE FLAT',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: AppColors.muted,
                  ),
                ),
              ),
              if (statusText != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _isApproved ? AppColors.greenBg : AppColors.amberBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _current!.status,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: _isApproved ? AppColors.greenInk : AppColors.amberInk,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _isPending || _isApproved
                ? 'You asked to leave flat ${widget.flatNumber} on ${shortDate(_current?.leavingDate)}.'
                : 'Plan to leave flat ${widget.flatNumber}? Tell the office here.',
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          if (!_isApproved) ...<Widget>[
            const SizedBox(height: 12),
            InkWell(
              onTap: _busy ? null : _pickDate,
              borderRadius: BorderRadius.circular(13),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFBFE),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _date == null ? 'Leaving date' : shortDate(_iso(_date!)),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _date == null ? FontWeight.normal : FontWeight.w700,
                          color: _date == null ? AppColors.muted : AppColors.text,
                        ),
                      ),
                    ),
                    const Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.muted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reason,
              minLines: 2,
              maxLines: 4,
              enabled: !_busy,
              decoration: const InputDecoration(
                hintText: 'Reason for leaving (for example: job change, moving to new city)',
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_isPending ? 'Update request' : 'Send request to office'),
              ),
            ),
            if (_isPending) ...<Widget>[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _busy ? null : _cancel,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  child: const Text('Cancel request'),
                ),
              ),
            ],
          ],
          if (_message != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _message!,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.greenInk),
            ),
          ],
        ],
      ),
    );
  }
}
