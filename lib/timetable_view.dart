import 'package:flutter/material.dart';
import 'portal_models.dart';
import 'portal_service.dart';

class TimetableView extends StatefulWidget {
  const TimetableView({
    super.key,
    this.filterSection,
    this.filterProfessor,
    this.isEditable = false,
  });

  final String? filterSection;
  final String? filterProfessor;
  final bool isEditable;

  @override
  State<TimetableView> createState() => _TimetableViewState();
}

class _TimetableViewState extends State<TimetableView> {
  String _selectedDay = 'All';
  String _selectedSection = 'All';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _days = ['All', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
  final List<String> _sections = ['All', 'CSE A', 'CSE B', 'CSE C', 'ISE A'];

  @override
  void initState() {
    super.initState();
    if (widget.filterSection != null) {
      _selectedSection = widget.filterSection!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PortalService.instance,
      builder: (context, _) {
        final allSlots = PortalService.instance.timetableSlots;
        final filtered = allSlots.where((slot) {
          if (_selectedDay != 'All' && slot.day != _selectedDay) return false;
          if (_selectedSection != 'All' && slot.section != _selectedSection) return false;
          if (widget.filterProfessor != null &&
              !slot.professorName.toLowerCase().contains(widget.filterProfessor!.toLowerCase())) {
            return false;
          }
          final q = _searchController.text.trim().toLowerCase();
          if (q.isNotEmpty) {
            final matchSub = slot.subject.toLowerCase().contains(q);
            final matchProf = slot.professorName.toLowerCase().contains(q);
            final matchRoom = slot.room.toLowerCase().contains(q);
            if (!matchSub && !matchProf && !matchRoom) return false;
          }
          return true;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Controls & Filters
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFDDE5E2)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    // Day Selector Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final day in _days)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(day),
                                selected: _selectedDay == day,
                                onSelected: (sel) {
                                  if (sel) setState(() => _selectedDay = day);
                                },
                                selectedColor: const Color(0xFF0E8F80),
                                labelStyle: TextStyle(
                                  color: _selectedDay == day ? Colors.white : const Color(0xFF1A2321),
                                  fontWeight: _selectedDay == day ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Section Dropdown & Search Bar
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.filterSection == null) ...[
                          const Text('Section: ', style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          DropdownButton<String>(
                            value: _selectedSection,
                            underline: const SizedBox(),
                            borderRadius: BorderRadius.circular(8),
                            items: _sections.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedSection = val);
                            },
                          ),
                          const SizedBox(width: 16),
                        ],
                        SizedBox(
                          width: 200,
                          height: 38,
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search subject...',
                              prefixIcon: const Icon(Icons.search, size: 18),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: Color(0xFFDDE5E2)),
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        if (widget.isEditable) ...[
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () => _showAddOrEditSlotDialog(context),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Slot'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0E8F80),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Timetable Slots List / Grid
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Column(
                      children: const [
                        Icon(Icons.calendar_month_outlined, size: 48, color: Colors.grey),
                        SizedBox(height: 12),
                        Text(
                          'No timetable classes scheduled for the selected filters.',
                          style: TextStyle(fontSize: 16, color: Color(0xFF66716E)),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 700;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isWide ? 2 : 1,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      mainAxisExtent: 140,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final slot = filtered[index];
                      return _buildSlotCard(slot, context);
                    },
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _buildSlotCard(TimetableSlot slot, BuildContext context) {
    final isLab = slot.subject.toLowerCase().contains('lab');

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isLab ? const Color(0xFF4D64D8).withValues(alpha: 0.3) : const Color(0xFFDDE5E2),
          width: isLab ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Day & Time Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F5F2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.schedule, size: 14, color: Color(0xFF0E8F80)),
                      const SizedBox(width: 5),
                      Text(
                        '${slot.day} • ${slot.time}',
                        style: const TextStyle(
                          color: Color(0xFF0E8F80),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                // Section Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isLab ? const Color(0xFFE8EBFA) : const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isLab ? const Color(0xFF4D64D8) : const Color(0xFFDDE5E2),
                    ),
                  ),
                  child: Text(
                    slot.section,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: isLab ? const Color(0xFF4D64D8) : const Color(0xFF1A2321),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Subject Title
            Text(
              slot.subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A2321),
              ),
            ),
            const Spacer(),

            // Professor & Room Footer
            Row(
              children: [
                const Icon(Icons.person_pin, size: 16, color: Color(0xFF66716E)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    slot.professorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF66716E),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(Icons.location_on_outlined, size: 15, color: Color(0xFF66716E)),
                const SizedBox(width: 2),
                Text(
                  slot.room,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF66716E),
                  ),
                ),
                if (widget.isEditable) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => _showAddOrEditSlotDialog(context, existing: slot),
                    child: const Icon(Icons.edit, size: 16, color: Color(0xFF0E8F80)),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddOrEditSlotDialog(BuildContext context, {TimetableSlot? existing}) {
    final dayCtrl = TextEditingController(text: existing?.day ?? 'Monday');
    final timeCtrl = TextEditingController(text: existing?.time ?? '09:00 AM - 10:00 AM');
    final sectionCtrl = TextEditingController(text: existing?.section ?? 'CSE A');
    final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
    final profCtrl = TextEditingController(text: existing?.professorName ?? 'Dr. Ramesh Sharma');
    final roomCtrl = TextEditingController(text: existing?.room ?? 'Room CS-201');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Timetable Slot' : 'Edit Timetable Slot'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: dayCtrl,
                decoration: const InputDecoration(labelText: 'Day (e.g. Monday)'),
              ),
              TextField(
                controller: timeCtrl,
                decoration: const InputDecoration(labelText: 'Time (e.g. 09:00 AM - 10:00 AM)'),
              ),
              TextField(
                controller: sectionCtrl,
                decoration: const InputDecoration(labelText: 'Section (e.g. CSE A)'),
              ),
              TextField(
                controller: subjectCtrl,
                decoration: const InputDecoration(labelText: 'Subject Name & Code'),
              ),
              TextField(
                controller: profCtrl,
                decoration: const InputDecoration(labelText: 'Assigned Professor'),
              ),
              TextField(
                controller: roomCtrl,
                decoration: const InputDecoration(labelText: 'Room / Lab'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final slots = List<TimetableSlot>.from(PortalService.instance.timetableSlots);
              if (existing != null) {
                final idx = slots.indexWhere((s) => s.id == existing.id);
                if (idx != -1) {
                  slots[idx] = TimetableSlot(
                    id: existing.id,
                    day: dayCtrl.text.trim(),
                    time: timeCtrl.text.trim(),
                    section: sectionCtrl.text.trim(),
                    subject: subjectCtrl.text.trim(),
                    professorName: profCtrl.text.trim(),
                    room: roomCtrl.text.trim(),
                  );
                }
              } else {
                slots.add(TimetableSlot(
                  id: 'tt_${DateTime.now().millisecondsSinceEpoch}',
                  day: dayCtrl.text.trim(),
                  time: timeCtrl.text.trim(),
                  section: sectionCtrl.text.trim(),
                  subject: subjectCtrl.text.trim(),
                  professorName: profCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                ));
              }
              PortalService.instance.saveTimetable(slots);
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
