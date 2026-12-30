import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/invoice.dart';
import '../theme/app_theme.dart';
import 'directory_screen.dart';
import 'history_screen.dart';
import 'invoice_editor_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  final AppStore store;

  const HomeShell({super.key, required this.store});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  Invoice? _editingInvoice;
  bool _isDuplicate = false;

  void _openInEditor(Invoice invoice, {bool duplicate = false}) {
    setState(() {
      _editingInvoice = invoice;
      _isDuplicate = duplicate;
      _tabIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    final body = IndexedStack(
      index: _tabIndex,
      children: [
        InvoiceEditorScreen(
          store: widget.store,
          initialInvoice: _editingInvoice,
          isDuplicate: _isDuplicate,
        ),
        HistoryScreen(
          store: widget.store,
          onEditInvoice: (inv) => _openInEditor(inv, duplicate: false),
          onDuplicateInvoice: (inv) => _openInEditor(inv, duplicate: true),
        ),
        DirectoryScreen(
          store: widget.store,
          onUseTemplate: (tpl) => _openInEditor(tpl, duplicate: true),
        ),
        SettingsScreen(store: widget.store),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: isWide ? 72 : 60,
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo_silday.png',
              height: isWide ? 44 : 36,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.cleaning_services,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Silday Invoices',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  'Silday Cleaning Services',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            if (isWide) ...[
              const SizedBox(width: 28),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _pillTab(0, Icons.receipt_long_outlined, 'Nuevo Invoice'),
                      const SizedBox(width: 8),
                      _pillTab(1, Icons.history_outlined, 'Historial'),
                      const SizedBox(width: 8),
                      _pillTab(2, Icons.folder_shared_outlined, 'Clientes y Catálogo'),
                      const SizedBox(width: 8),
                      _pillTab(3, Icons.settings_outlined, 'Ajustes'),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: body,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _tabIndex,
              backgroundColor: Colors.white,
              indicatorColor: AppTheme.primarySoft,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long, color: AppTheme.primary),
                  label: 'Nuevo',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history, color: AppTheme.primary),
                  label: 'Historial',
                ),
                NavigationDestination(
                  icon: Icon(Icons.folder_shared_outlined),
                  selectedIcon: Icon(Icons.folder_shared, color: AppTheme.primary),
                  label: 'Catálogo',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings, color: AppTheme.primary),
                  label: 'Ajustes',
                ),
              ],
            ),
    );
  }

  Widget _pillTab(int index, IconData icon, String label) {
    final selected = _tabIndex == index;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => setState(() => _tabIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primarySoft : AppTheme.background,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppTheme.primary : AppTheme.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppTheme.primary : AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
