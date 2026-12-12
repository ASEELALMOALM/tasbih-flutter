  Widget _buildKhatmaCard(Color cardColor, Color primaryColor) {
    final progress = _khatmaPagesRead / quran.totalPagesCount;
    return Card(
      color: cardColor,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'متابعة ختمة القرآن (الورد اليومي)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                Text(
                  '$_khatmaPagesRead / ${quran.totalPagesCount} ص',
                  style: const TextStyle(
                    color: Color(0xFFC59B6D),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              color: const Color(0xFFC59B6D),
              backgroundColor: primaryColor.withOpacity(0.15),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 6,
                  children: [4, 10, 20].map((g) {
                    final selected = _khatmaDailyGoal == g;
                    return ChoiceChip(
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      label: Text('$g ص'),
                      selected: selected,
                      selectedColor: primaryColor,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) => _setDailyGoal(g),
                    );
                  }).toList(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'تصفير الختمة',
                      icon: const Icon(Icons.refresh, size: 20),
                      onPressed: () => _updateKhatma(-_khatmaPagesRead),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      onPressed: () => _updateKhatma(_khatmaDailyGoal),
                      icon: const Icon(Icons.check, size: 16),
                      label: Text('أتممت $_khatmaDailyGoal ص'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
