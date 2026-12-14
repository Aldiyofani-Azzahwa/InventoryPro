import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:inventory_pro/controllers/auth_controller.dart';

class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find<AuthController>();

    const sampleItems = [
      {'sku': 'INV-001', 'name': 'Barcode Scanner USB', 'stock': '24 unit'},
      {'sku': 'INV-002', 'name': 'Thermal Label Roll 58mm', 'stock': '120 roll'},
      {'sku': 'INV-003', 'name': 'Pallet Plastik Heavy Duty', 'stock': '18 unit'},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        foregroundColor: Colors.white,
        title: const Text('Inventory Pro'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: authController.logout,
            icon: const Icon(Icons.logout, color: Color(0xFF22D3EE)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF22D3EE).withValues(alpha: 0.4),
                ),
              ),
              child: Obx(
                    () => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Token Tersimpan (FlutterSecureStorage)',
                      style: TextStyle(
                        color: Color(0xFF22D3EE),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      authController.token.value.isEmpty
                          ? '-'
                          : authController.token.value,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Daftar Inventaris',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: sampleItems.length,
                itemBuilder: (context, index) {
                  final item = sampleItems[index];
                  return Card(
                    color: const Color(0xFF111827),
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFF1E293B)),
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.widgets_outlined,
                        color: Color(0xFF22D3EE),
                      ),
                      title: Text(
                        item['name'] ?? '-',
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        'Kode: ${item['sku'] ?? '-'}',
                        style: const TextStyle(color: Color(0xFF94A3B8)),
                      ),
                      trailing: Text(
                        item['stock'] ?? '-',
                        style: const TextStyle(
                          color: Color(0xFF22D3EE),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}