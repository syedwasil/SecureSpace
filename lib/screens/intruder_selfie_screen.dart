import 'dart:io';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/colors.dart';
import 'package:intl/intl.dart';

class IntruderSelfieScreen extends StatefulWidget {
  const IntruderSelfieScreen({super.key});

  @override
  State<IntruderSelfieScreen> createState() => _IntruderSelfieScreenState();
}

class _IntruderSelfieScreenState extends State<IntruderSelfieScreen> {
  final AuthService _auth = AuthService();
  List<String> _selfies = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSelfies();
  }

  Future<void> _loadSelfies() async {
    final list = await _auth.getIntruderSelfies();
    if (mounted) {
      setState(() {
        _selfies = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('INTRUDER LOGS'),
        actions: [
          if (_selfies.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: AppColors.danger),
              onPressed: _showClearConfirm,
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _selfies.isEmpty
              ? _buildEmptyState()
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: _selfies.length,
                  itemBuilder: (context, index) =>
                      _buildSelfieCard(_selfies[index]),
                ),
    );
  }

  Widget _buildSelfieCard(String path) {
    final file = File(path);
    final date = file.lastModifiedSync();
    final formattedDate = DateFormat('MMM d, HH:mm').format(date);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Image.file(
                  file,
                  fit: BoxFit.cover,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  formattedDate,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: () => _deleteSelfie(path),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.camera_front_outlined,
              size: 64, color: AppColors.textHint.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          const Text(
            'NO BREACHES DETECTED',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AppColors.textHint,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'System integrity is currently 100%',
            style: TextStyle(fontSize: 12, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSelfie(String path) async {
    await _auth.deleteIntruderSelfie(path);
    _loadSelfies();
  }

  void _showClearConfirm() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('PURGE LOGS',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AppColors.danger)),
        content: const Text('Delete all captured intruder photos permanently?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('CANCEL')),
          TextButton(
            onPressed: () async {
              final nav = Navigator.of(context);
              for (final s in _selfies) {
                await _auth.deleteIntruderSelfie(s);
              }
              if (mounted) {
                nav.pop();
              }
              _loadSelfies();
            },
            child:
                const Text('PURGE', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}
