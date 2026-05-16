import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';
import '../theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Profile & Settings', style: Theme.of(context).textTheme.titleLarge),
        actions: [
          IconButton(
            icon: const Icon(Iconsax.logout, color: AppTheme.expense),
            onPressed: () {},
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.primary.withAlpha(50),
                      border: Border.all(color: AppTheme.primary, width: 2),
                    ),
                    child: const Icon(Iconsax.user, size: 40, color: AppTheme.primary),
                  ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.accent,
                    ),
                    child: const Icon(Iconsax.edit_2, size: 14, color: Colors.white),
                  )
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('John Doe', style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 24)),
            const SizedBox(height: 4),
            Text('john.doe@example.com', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 40),
            
            _buildSectionHeader('Preferences', context),
            _buildSettingsTile(Iconsax.moon, 'Dark Mode', context, trailing: Switch(
              value: isDark,
              onChanged: (val) {
                themeProvider.toggleTheme();
              },
              activeThumbColor: AppTheme.primary,
            )),
            _buildSettingsTile(Iconsax.notification, 'Notifications', context),
            _buildSettingsTile(Iconsax.global, 'Language', context, trailing: const Text('English', style: TextStyle(color: Colors.grey))),
            
            const SizedBox(height: 30),
            _buildSectionHeader('Account', context),
            _buildSettingsTile(Iconsax.wallet, 'My Wallets', context),
            _buildSettingsTile(Iconsax.lock, 'Security', context),
            _buildSettingsTile(Iconsax.document_download, 'Export Data', context),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 16),
        ),
      ),
    );
  }

  Widget _buildSettingsTile(IconData icon, String title, BuildContext context, {Widget? trailing}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(title, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16)),
          ),
          if (trailing != null) trailing
          else Icon(Icons.arrow_forward_ios, color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight, size: 16),
        ],
      ),
    );
  }
}
