import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/security/secure_screen.dart';
import '../../data/db/vault_database.dart';
import 'authorship_record.dart';
import 'owner_info_config.dart';
import 'owner_info_validation.dart';

class OwnerInfoLabels {
  const OwnerInfoLabels({
    this.title = 'Owner Information',
    this.name = 'Name',
    this.phone1 = 'Phone 1',
    this.phone2 = 'Phone 2',
    this.dateOfBirth = 'Date of Birth (YYYY-MM-DD)',
    this.maskedId = 'Masked ID Number',
    this.notes = 'Notes',
    this.edit = 'Edit',
    this.save = 'Save',
    this.cancel = 'Cancel',
    this.retry = 'Retry',
    this.saved = 'Information saved successfully.',
    this.notProvided = 'Not provided',
    this.privacyNote = 'Stored only on this phone, encrypted.',
    this.nameTooLong = 'Name must not exceed 80 characters.',
    this.phoneInvalidCharacters = 'Phone number contains invalid characters.',
    this.phoneInvalidLength = 'Phone number must contain 7 to 16 digits.',
    this.dateInvalidFormat = 'Use the YYYY-MM-DD date format.',
    this.dateInvalid = 'Please enter a valid calendar date.',
    this.dateInFuture = 'Date of birth cannot be in the future.',
    this.maskedIdInvalidCharacters =
        'ID may contain only digits, X and hyphens.',
    this.maskedIdInsufficientMasking =
        'ID must contain at least 6 consecutive uppercase X characters.',
    this.maskedIdTooManyDigits =
        'ID must contain no more than 9 digits.',
    this.notesTooLong = 'Notes must not exceed 500 characters.',
    this.saveError = 'Unable to save information. Please try again.',
    this.loadError = 'Unable to load owner information.',
  });

  final String title;
  final String name;
  final String phone1;
  final String phone2;
  final String dateOfBirth;
  final String maskedId;
  final String notes;

  final String edit;
  final String save;
  final String cancel;
  final String retry;
  final String saved;
  final String notProvided;

  final String privacyNote;

  final String nameTooLong;
  final String phoneInvalidCharacters;
  final String phoneInvalidLength;
  final String dateInvalidFormat;
  final String dateInvalid;
  final String dateInFuture;
  final String maskedIdInvalidCharacters;
  final String maskedIdInsufficientMasking;
  final String maskedIdTooManyDigits;
  final String notesTooLong;

  final String saveError;
  final String loadError;
}

class OwnerInfoPage extends StatefulWidget {
  const OwnerInfoPage({
    super.key,
    required this.db,
    this.labels = const OwnerInfoLabels(),
    this.copyrightLine = kOwnerCopyrightLine,
  });

  final VaultDatabase db;
  final OwnerInfoLabels labels;

  /// Shown under the card only when it is not empty (see owner_info_config.dart).
  final String copyrightLine;

  @override
  State<OwnerInfoPage> createState() => _OwnerInfoPageState();
}

class _OwnerInfoPageState extends State<OwnerInfoPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phone1Controller;
  late final TextEditingController _phone2Controller;
  late final TextEditingController _dateController;
  late final TextEditingController _maskedIdController;
  late final TextEditingController _notesController;

  OwnerProfileRow? _owner;

  bool _loading = true;
  bool _editing = false;
  bool _saving = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController();
    _phone1Controller = TextEditingController();
    _phone2Controller = TextEditingController();
    _dateController = TextEditingController();
    _maskedIdController = TextEditingController();
    _notesController = TextEditingController();

    unawaited(SecureScreen.acquire());
    unawaited(_loadOwner());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phone1Controller.dispose();
    _phone2Controller.dispose();
    _dateController.dispose();
    _maskedIdController.dispose();
    _notesController.dispose();
    unawaited(SecureScreen.release());

    super.dispose();
  }

  Future<void> _loadOwner() async {
    try {
      final owner = await widget.db.owner();

      if (!mounted) return;

      setState(() {
        _owner = owner;
        _loading = false;
        _editing = owner == null;
        _loadFailed = false;
      });

      if (owner != null) {
        _populateControllers(owner);
      }
    } on Object catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _editing = false;
        _loadFailed = true;
      });

      _showMessage(widget.labels.loadError);
    }
  }

  void _populateControllers(OwnerProfileRow owner) {
    _nameController.text = owner.displayName ?? '';
    _phone1Controller.text = owner.phone1 ?? '';
    _phone2Controller.text = owner.phone2 ?? '';
    _dateController.text = owner.dateOfBirth ?? '';
    _maskedIdController.text = owner.idMasked ?? '';
    _notesController.text = owner.notes ?? '';
  }

  void _clearControllers() {
    _nameController.clear();
    _phone1Controller.clear();
    _phone2Controller.clear();
    _dateController.clear();
    _maskedIdController.clear();
    _notesController.clear();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }

  String? _validationMessage(String? errorCode) {
    if (errorCode == null) return null;

    final labels = widget.labels;

    switch (errorCode) {
      case 'name_too_long':
        return labels.nameTooLong;

      case 'phone_invalid_characters':
        return labels.phoneInvalidCharacters;

      case 'phone_invalid_length':
        return labels.phoneInvalidLength;

      case 'date_invalid_format':
        return labels.dateInvalidFormat;

      case 'date_invalid':
        return labels.dateInvalid;

      case 'date_in_future':
        return labels.dateInFuture;

      case 'masked_id_invalid_characters':
        return labels.maskedIdInvalidCharacters;

      case 'masked_id_insufficient_masking':
        return labels.maskedIdInsufficientMasking;

      case 'masked_id_too_many_digits':
        return labels.maskedIdTooManyDigits;

      case 'notes_too_long':
        return labels.notesTooLong;

      default:
        return null;
    }
  }

  String? _validateName(String? value) {
    return _validationMessage(
      OwnerInfoValidation.name(value),
    );
  }

  String? _validatePhone(String? value) {
    return _validationMessage(
      OwnerInfoValidation.phone(value),
    );
  }

  String? _validateDate(String? value) {
    return _validationMessage(
      OwnerInfoValidation.dateOfBirth(value),
    );
  }

  String? _validateMaskedId(String? value) {
    return _validationMessage(
      OwnerInfoValidation.maskedId(value),
    );
  }

  String? _validateNotes(String? value) {
    return _validationMessage(
      OwnerInfoValidation.notes(value),
    );
  }

  String? _nullableValue(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _saveOwner() async {
    if (_saving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      await widget.db.saveOwner(
        displayName: _nullableValue(_nameController.text),
        phone1: _nullableValue(_phone1Controller.text),
        phone2: _nullableValue(_phone2Controller.text),
        dateOfBirth: _nullableValue(_dateController.text),
        idMasked: _maskedIdController.text.trim().isEmpty
            ? null
            : OwnerInfoValidation.normalizeMaskedId(
                _maskedIdController.text,
              ),
        notes: _nullableValue(_notesController.text),
      );

      if (!mounted) return;

      final updatedOwner = await widget.db.owner();

      if (!mounted) return;

      setState(() {
        _owner = updatedOwner;
        _editing = false;
        _saving = false;
      });

      if (updatedOwner != null) {
        _populateControllers(updatedOwner);
      }

      _showMessage(widget.labels.saved);
    } on Object catch (_) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage(widget.labels.saveError);
    }
  }

  void _startEditing() {
    if (_owner != null) {
      _populateControllers(_owner!);
    }

    setState(() {
      _editing = true;
    });
  }

  void _cancelEditing() {
    if (_owner == null) {
      _clearControllers();

      setState(() {
        _editing = true;
      });

      return;
    }

    _populateControllers(_owner!);

    setState(() {
      _editing = false;
    });
  }

  Widget _buildReadOnlyRow({
    required String label,
    required String? value,
    bool selectable = false,
    bool ltr = false,
    int maxLines = 1,
  }) {
    final theme = Theme.of(context);
    final hasValue = value != null && value.isNotEmpty;
    final displayValue = hasValue ? value : widget.labels.notProvided;

    // Numbers (phone, date, ID) always read left-to-right, even in Urdu/Arabic.
    final TextDirection? direction =
        (ltr && hasValue) ? TextDirection.ltr : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 5),
          if (selectable)
            SelectableText(
              displayValue,
              maxLines: maxLines,
              textDirection: direction,
              style: theme.textTheme.bodyLarge,
            )
          else
            Text(
              displayValue,
              maxLines: maxLines,
              textDirection: direction,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge,
            ),
          const SizedBox(height: 4),
          Divider(
            color: theme.colorScheme.outlineVariant,
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    int? maxLength,
    bool forceLtr = false,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        maxLines: maxLines,
        maxLength: maxLength,
        textCapitalization: textCapitalization,
        textDirection: forceLtr ? TextDirection.ltr : Directionality.of(context),
        // Personal details: keep them out of keyboard suggestions and learning.
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        style: theme.textTheme.bodyLarge,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: theme.colorScheme.outline,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: theme.colorScheme.primary,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReadOnlyView() {
    final owner = _owner;

    if (owner == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildReadOnlyRow(
          label: widget.labels.name,
          value: owner.displayName,
        ),
        _buildReadOnlyRow(
          label: widget.labels.phone1,
          value: owner.phone1,
          selectable: true,
          ltr: true,
        ),
        _buildReadOnlyRow(
          label: widget.labels.phone2,
          value: owner.phone2,
          selectable: true,
          ltr: true,
        ),
        _buildReadOnlyRow(
          label: widget.labels.dateOfBirth,
          value: owner.dateOfBirth,
          ltr: true,
        ),
        _buildReadOnlyRow(
          label: widget.labels.maskedId,
          value: owner.idMasked,
          ltr: true,
        ),
        _buildReadOnlyRow(
          label: widget.labels.notes,
          value: owner.notes,
          maxLines: 10,
        ),
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FilledButton.icon(
            onPressed: _startEditing,
            icon: const Icon(Icons.edit_outlined),
            label: Text(widget.labels.edit),
          ),
        ),
      ],
    );
  }

  Widget _buildEditView() {
    final labels = widget.labels;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTextField(
            label: labels.name,
            controller: _nameController,
            validator: _validateName,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
          ),
          _buildTextField(
            label: labels.phone1,
            controller: _phone1Controller,
            validator: _validatePhone,
            keyboardType: TextInputType.phone,
            forceLtr: true,
          ),
          _buildTextField(
            label: labels.phone2,
            controller: _phone2Controller,
            validator: _validatePhone,
            keyboardType: TextInputType.phone,
            forceLtr: true,
          ),
          _buildTextField(
            label: labels.dateOfBirth,
            controller: _dateController,
            validator: _validateDate,
            keyboardType: TextInputType.datetime,
            forceLtr: true,
          ),
          _buildTextField(
            label: labels.maskedId,
            controller: _maskedIdController,
            validator: _validateMaskedId,
            keyboardType: TextInputType.text,
            forceLtr: true,
            textCapitalization: TextCapitalization.characters,
          ),
          _buildTextField(
            label: labels.notes,
            controller: _notesController,
            validator: _validateNotes,
            keyboardType: TextInputType.multiline,
            maxLines: 4,
            maxLength: 500,
          ),
          const SizedBox(height: 12),
          Text(
            labels.privacyNote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.secondary,
                ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : _cancelEditing,
                  child: Text(labels.cancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _saveOwner,
                  child: _saving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : Text(labels.save),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Fixed authorship record (English only). Read from the obfuscated, checksummed blob.
  Widget _authorshipCard(ThemeData theme) {
    final rows = AuthorshipRecord.read();
    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Authorship Record', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            if (rows == null)
              Text('The authorship record could not be verified.', style: TextStyle(color: theme.colorScheme.error))
            else
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r[0], style: theme.textTheme.labelSmall),
                      SelectableText(r.length > 1 ? r[1] : '', style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.labels.title),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : _loadFailed
                ? Center(
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _loading = true;
                          _loadFailed = false;
                        });
                        unawaited(_loadOwner());
                      },
                      child: Text(widget.labels.retry),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      20,
                      20,
                      20,
                      32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          color: theme.colorScheme.surfaceContainerLow,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: _editing
                                ? _buildEditView()
                                : _buildReadOnlyView(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _authorshipCard(theme),
                        if (widget.copyrightLine.trim().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            widget.copyrightLine,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }
}
