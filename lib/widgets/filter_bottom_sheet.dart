import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:iconsax/iconsax.dart';
import '../providers/ctf_provider.dart';
import '../theme/app_theme.dart';

class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const FilterBottomSheet(),
    );
  }
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  final List<String> _formatOptions = [
    'Jeopardy',
    'Attack-Defense',
    'King of the Hill',
    'Mixed',
    'Other',
  ];

  final List<String> _statusOptions = [
    'Live Now',
    'Upcoming',
    'Ended',
  ];

  String? _selectedFormat;
  String? _selectedStatus;
  DateTime? _startDate;
  DateTime? _endDate;
  bool? _isOnsite;

  @override
  void initState() {
    super.initState();
    // Initialize with current filter values
    final ctfProvider = Provider.of<CTFProvider>(context, listen: false);
    _selectedFormat = ctfProvider.formatFilter;
    _selectedStatus = ctfProvider.statusFilter;
    _startDate = ctfProvider.startDate;
    _endDate = ctfProvider.endDate;
    _isOnsite = ctfProvider.isOnsiteFilter;
  }

  Future<void> _selectStartDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppTheme.textColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _startDate = picked;
        // If end date is before start date, update end date
        if (_endDate != null && _endDate!.isBefore(_startDate!)) {
          _endDate = _startDate!.add(const Duration(days: 7));
        }
      });
    }
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _endDate ??
          (_startDate?.add(const Duration(days: 7)) ?? DateTime.now()),
      firstDate: _startDate ?? DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppTheme.textColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _endDate = picked;
      });
    }
  }

  void _applyFilters() {
    final ctfProvider = Provider.of<CTFProvider>(context, listen: false);
    ctfProvider.setFormatFilter(_selectedFormat);
    ctfProvider.setStatusFilter(_selectedStatus);
    ctfProvider.setDateFilter(_startDate, _endDate);
    ctfProvider.setIsOnsiteFilter(_isOnsite);
    Navigator.pop(context);
  }

  void _resetFilters() {
    setState(() {
      _selectedFormat = null;
      _selectedStatus = null;
      _startDate = null;
      _endDate = null;
      _isOnsite = null;
    });
  }

  bool get _hasActiveFilters =>
      _selectedFormat != null ||
      _selectedStatus != null ||
      _startDate != null ||
      _endDate != null ||
      _isOnsite != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Handle indicator
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(
                  Iconsax.filter,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Filter Events',
                    style: AppTheme.titleLarge.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _hasActiveFilters ? _resetFilters : null,
                  child: Text(
                    'Reset',
                    style: AppTheme.bodyMedium.copyWith(
                      color:
                          _hasActiveFilters
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface.withOpacity(0.5),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Format Section
                  _buildFilterSection(
                    icon: Iconsax.category,
                    title: 'Event Format',
                    child: _buildFormatFilters(theme),
                  ),

                  const SizedBox(height: 32),

                  // Status Section
                  _buildFilterSection(
                    icon: Iconsax.status,
                    title: 'Event Status',
                    child: _buildStatusFilters(theme),
                  ),

                  const SizedBox(height: 32),

                  // Location Section
                  _buildFilterSection(
                    icon: Iconsax.location,
                    title: 'Location Type',
                    child: _buildLocationFilters(theme),
                  ),

                  const SizedBox(height: 32),

                  // Date Range Section
                  _buildFilterSection(
                    icon: Iconsax.calendar,
                    title: 'Date Range',
                    child: _buildDateFilters(theme),
                  ),

                  const SizedBox(height: 32),

                  // Filter Summary
                  if (_hasActiveFilters) _buildFilterSummary(theme),
                ],
              ),
            ),
          ),

          // Bottom Actions
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                  width: 1,
                ),
              ),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: theme.colorScheme.outline),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _applyFilters,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        _hasActiveFilters ? 'Apply Filters' : 'Show All Events',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: AppTheme.titleMedium.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        child,
      ],
    );
  }

  Widget _buildFormatFilters(ThemeData theme) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children:
          _formatOptions.map((format) {
            final isSelected = _selectedFormat == format;

            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedFormat = isSelected ? null : format;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outline.withOpacity(0.3),
                    width: 1.5,
                  ),
                  boxShadow:
                      isSelected
                          ? [
                            BoxShadow(
                              color: theme.colorScheme.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                          : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(
                          Icons.check_circle,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    Text(
                      format,
                      style: AppTheme.bodyMedium.copyWith(
                        color:
                            isSelected
                                ? Colors.white
                                : theme.colorScheme.onSurface,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
    );
  }

  Widget _buildStatusFilters(ThemeData theme) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children:
          _statusOptions.map((status) {
            final isSelected = _selectedStatus == status;

            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedStatus = isSelected ? null : status;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outline.withOpacity(0.3),
                    width: 1.5,
                  ),
                  boxShadow:
                      isSelected
                          ? [
                            BoxShadow(
                              color: theme.colorScheme.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                          : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(
                          Icons.check_circle,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    Icon(
                      _getStatusIcon(status),
                      size: 16,
                      color: isSelected ? Colors.white : _getStatusColor(status),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status,
                      style: AppTheme.bodyMedium.copyWith(
                        color:
                            isSelected
                                ? Colors.white
                                : theme.colorScheme.onSurface,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
    );
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'Live Now':
        return Iconsax.play_circle5;
      case 'Upcoming':
        return Icons.schedule_rounded;
      case 'Ended':
        return Icons.check_circle_rounded;
      default:
        return Iconsax.calendar5;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Live Now':
        return AppTheme.successColor;
      case 'Upcoming':
        return AppTheme.infoColor;
      case 'Ended':
        return AppTheme.subtitleColor;
      default:
        return AppTheme.textColor;
    }
  }

  Widget _buildLocationFilters(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _buildLocationOption(
            theme: theme,
            label: 'Online',
            icon: Iconsax.global,
            isSelected: _isOnsite == false,
            onTap: () {
              setState(() {
                _isOnsite = _isOnsite == false ? null : false;
              });
            },
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildLocationOption(
            theme: theme,
            label: 'Local',
            icon: Iconsax.location,
            isSelected: _isOnsite == true,
            onTap: () {
              setState(() {
                _isOnsite = _isOnsite == true ? null : true;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLocationOption({
    required ThemeData theme,
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? theme.colorScheme.primary.withOpacity(0.1)
                  : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 24,
              color:
                  isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface.withOpacity(0.7),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                color:
                    isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            if (isSelected)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Icon(
                  Icons.check_circle,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateFilters(ThemeData theme) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildDateSelector(
                theme: theme,
                label: 'Start Date',
                date: _startDate,
                onTap: () => _selectStartDate(context),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildDateSelector(
                theme: theme,
                label: 'End Date',
                date: _endDate,
                onTap: () => _selectEndDate(context),
              ),
            ),
          ],
        ),
        if (_startDate != null || _endDate != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _startDate = null;
                        _endDate = null;
                      });
                    },
                    icon: Icon(
                      Icons.clear,
                      size: 16,
                      color: theme.colorScheme.error,
                    ),
                    label: Text(
                      'Clear Date Range',
                      style: AppTheme.bodySmall.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDateSelector({
    required ThemeData theme,
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    final hasDate = date != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              hasDate
                  ? theme.colorScheme.primary.withOpacity(0.05)
                  : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                hasDate
                    ? theme.colorScheme.primary.withOpacity(0.3)
                    : theme.colorScheme.outline.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Iconsax.calendar_1,
                  size: 16,
                  color:
                      hasDate
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface.withOpacity(0.6),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: AppTheme.labelMedium.copyWith(
                    color:
                        hasDate
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface.withOpacity(0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              hasDate ? DateFormat.yMMMd().format(date) : 'Not set',
              style: AppTheme.bodyMedium.copyWith(
                color:
                    hasDate
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurface.withOpacity(0.5),
                fontWeight: hasDate ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterSummary(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Iconsax.info_circle,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Active Filters',
                style: AppTheme.titleSmall.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._buildFilterSummaryItems(theme),
        ],
      ),
    );
  }

  List<Widget> _buildFilterSummaryItems(ThemeData theme) {
    final List<Widget> items = [];

    if (_selectedFormat != null) {
      items.add(_buildSummaryItem(theme, 'Format', _selectedFormat!));
    }

    if (_selectedStatus != null) {
      items.add(_buildSummaryItem(theme, 'Status', _selectedStatus!));
    }

    if (_isOnsite != null) {
      items.add(
        _buildSummaryItem(theme, 'Location', _isOnsite! ? 'Local' : 'Online'),
      );
    }

    if (_startDate != null) {
      items.add(
        _buildSummaryItem(
          theme,
          'Start Date',
          DateFormat.yMMMd().format(_startDate!),
        ),
      );
    }

    if (_endDate != null) {
      items.add(
        _buildSummaryItem(
          theme,
          'End Date',
          DateFormat.yMMMd().format(_endDate!),
        ),
      );
    }

    return items;
  }

  Widget _buildSummaryItem(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: AppTheme.bodyMedium.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: AppTheme.bodyMedium.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
