// lib/screens/app_drawer.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../screens/Sales/treasury_screen.dart';
import 'backup_screen.dart';
import 'partners_settings_screen.dart';
import 'settings_screen.dart';
import '../screens/reports/reports_screen.dart';


// ── ألوان الثيم التلجي ──
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF37474F);
const _kText2   = Color(0xFF78909C);
const _kBlue    = Color(0xFF1E88E5);

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFF3F8FB),
      child: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                _buildSectionTitle('التقارير والإحصائيات'),
                _buildDrawerItem(
                  context,
                  icon: Icons.bar_chart_rounded,
                  title: 'لوحة التقارير الشاملة',
                  color: Colors.blue,
                  onTap: () => _navigate(context, const ReportsScreen()),
                ),
                
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Divider(color: _kBorder)),
                
                _buildSectionTitle('المالية والشركاء'),
                _buildDrawerItem(
                  context,
                  icon: Icons.people_alt_rounded,
                  title: 'إدارة الشركاء ورأس المال',
                  color: Colors.purple,
                  onTap: () => _navigate(context, const PartnersSettingsScreen()),
                ),
                _buildDrawerItem(
  context,
  icon: Icons.account_balance_wallet_rounded,
  title: 'الخزينة والتحويلات الداخلية',
  color: Colors.indigo,
  onTap: () => _navigate(context, const TreasuryScreen()),
),

                const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Divider(color: _kBorder)),
                
                _buildSectionTitle('إدارة النظام'),
                _buildDrawerItem(
                  context,
                  icon: Icons.settings_rounded,
                  title: 'الإعدادات العامة',
                  color: Colors.teal,
                  onTap: () => _navigate(context, const SettingsScreen()),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.cloud_sync_rounded,
                  title: 'النسخ الاحتياطي والاستعادة',
                  color: Colors.orange,
                  onTap: () => _navigate(context, const BackupScreen()),
                ),
              ],
            ),
          ),
          _buildFooter(),
        ],
      ),
    );
  }

  // ─── Header (متناسق مع الـ Home Screen) ───
  Widget _buildHeader(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return Container(
          padding: const EdgeInsets.only(top: 50, bottom: 20, left: 16, right: 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [_kBlue, Color(0xFF42A5F5)], begin: Alignment.topRight, end: Alignment.bottomLeft),
          ),
          child: Row(
            children: [
              Container(
                width: 60, height: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.4), width: 1.5),
                ),
                child: settings.logoPath != null && settings.logoPath!.isNotEmpty
                    ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(settings.logoPath!), fit: BoxFit.cover))
                    : const Icon(Icons.storefront_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      settings.companyName.isEmpty ? 'اسم الشركة' : settings.companyName,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      settings.userName.isEmpty ? 'مدير النظام' : settings.userName,
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── عناصر القائمة ───
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _kText2, letterSpacing: 0.5)),
    );
  }

  Widget _buildDrawerItem(BuildContext context, {required IconData icon, required String title, required Color color, required VoidCallback onTap}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        hoverColor: color.withOpacity(0.05),
        splashColor: color.withOpacity(0.1),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _kText1)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _kBorder),
      ),
    );
  }

  // ─── Footer ───
  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: _kSurface,
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.verified_user_rounded, size: 16, color: Colors.green[600]),
          const SizedBox(width: 8),
          const Text('Meezan ميزان - V 1.0.0', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kText2)),
        ],
      ),
    );
  }

  // Helper للـ Navigation عشان يقفل الـ Drawer الأول
  void _navigate(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}