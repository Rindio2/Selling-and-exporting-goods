import 'package:flutter/material.dart';
import '../widgets/brand_logo.dart';
import 'add_invoice_screen.dart';
import 'invoice_list_screen.dart';
import 'product_catalog_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 1;

  final List<Widget> _pages = [
    const InvoiceListScreen(),
    const AddInvoiceScreen(),
    const ProductCatalogScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Danh Sách Bill',
          ),
          const NavigationDestination(
            icon: BrandLogo(size: 26),
            selectedIcon: BrandLogo(size: 30),
            label: 'Tạo Bill',
          ),
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Kho Hàng',
          ),
        ],
      ),
    );
  }
}
