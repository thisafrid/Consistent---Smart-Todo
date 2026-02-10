
  Future<void> _showSnoozeOptions() async {
    await showSnoozeBottomSheet(context, _editedTask);
    // Refresh task after bottom sheet closes (it updates provider directly)
    if (mounted) {
      final updatedTask = ref.read(taskListProvider).state.tasks
          .firstWhere((t) => t.id == _editedTask.id, orElse: () => _editedTask);
      setState(() {
        _editedTask = updatedTask;
      });
    }
  }

  Future<void> _cancelSnooze() async {
    try {
      final updatedTask = await SnoozeService.instance.cancelSnooze(widget.task);
      if (mounted) {
        setState(() {
          _editedTask = updatedTask;
        });
        // Update provider
        ref.read(taskListProvider).updateTask(updatedTask);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Snooze cancelled'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      developer.log('Failed to cancel snooze', error: e);
    }
  }

  Widget _buildSnoozeSection(bool isDark) {
    if (!_editedTask.isSnoozed) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark 
            ? const Color(0xFF1E1E1E) 
            : const Color(0xFFFFF3E0), // Light orange background for light mode
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark 
              ? Colors.orange.withOpacity(0.3) 
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.snooze_rounded, color: Colors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Snoozed',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.orange[200] : Colors.orange[900],
                  ),
                ),
                Text(
                  'Until ${SnoozeService.formatSnoozeTime(_editedTask.snoozedUntil!)}',
                  style: TextStyle(
                    color: isDark ? Colors.orange[100] : Colors.orange[800],
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _cancelSnooze,
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
