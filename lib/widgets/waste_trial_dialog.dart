import 'package:flutter/material.dart';

/// A dialog that prompts the user to justify a wasted expense.
///
/// Returns the plea [String] via [Navigator.pop] when submitted,
/// or `null` if dismissed.
class WasteTrialDialog extends StatefulWidget {
  const WasteTrialDialog({super.key});

  @override
  State<WasteTrialDialog> createState() => _WasteTrialDialogState();
}

class _WasteTrialDialogState extends State<WasteTrialDialog> {
  final TextEditingController _pleaController = TextEditingController();

  @override
  void dispose() {
    _pleaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      title: const Column(
        children: [
          Text('⚖️', style: TextStyle(fontSize: 42)),
          SizedBox(height: 8),
          Text(
            '유죄!',
            style: TextStyle(
              color: Color(0xFFD83F49),
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            '이 지출은 과연 정당했는가?',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '판사님께 한 줄 변명을 제출해야 지출을 저장할 수 있습니다.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF858B98)),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pleaController,
            autofocus: true,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: '예: 오늘 너무 힘들어서 꼭 필요했어요.',
              filled: true,
              fillColor: const Color(0xFFF7F8FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () {
              final plea = _pleaController.text.trim();
              if (plea.isEmpty) return;
              Navigator.pop(context, plea);
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD64B50),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('변명 제출하고 저장하기'),
          ),
        ),
      ],
    );
  }
}
