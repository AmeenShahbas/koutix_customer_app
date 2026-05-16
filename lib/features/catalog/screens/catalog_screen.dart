import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/store_theme_provider.dart';
import '../../../core/utils/formatters.dart';

// ── Models ─────────────────────────────────────────────────────────────────
class CategoryModel {
  final String id;
  final String name;

  CategoryModel({required this.id, required this.name});

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? '',
    );
  }
}

class ProductModel {
  final String id;
  final String name;
  final String? description;
  final double price;
  final String? imageUrl;
  final String categoryId;
  final String? categoryName;
  final int stock;
  final String? barcode;

  ProductModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    this.imageUrl,
    required this.categoryId,
    this.categoryName,
    required this.stock,
    this.barcode,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    String? firstImage;
    final images = json['images'];
    if (images is List && images.isNotEmpty) {
      firstImage = images.first?.toString();
    }
    final name = (json['name'] ?? '').toString().trim();
    final fallbackName = name.isNotEmpty
        ? name
        : (json['barcode'] ?? json['sku'] ?? 'Unnamed item').toString();
    return ProductModel(
      id: json['id'] ?? json['_id'] ?? '',
      name: fallbackName,
      description: json['description'],
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse('${json['price'] ?? ''}') ?? 0.0,
      imageUrl: json['imageUrl'] ?? json['image'] ?? firstImage,
      categoryId: json['categoryId'] ?? json['category'] ?? '',
      categoryName: json['categoryName'],
      stock: json['stock'] ?? json['quantity'] ?? 0,
      barcode: json['barcode'],
    );
  }

  bool get isInStock => stock > 0;
  bool get isLowStock => stock > 0 && stock <= 5;
}

// ── Providers ──────────────────────────────────────────────────────────────
final categoriesProvider = FutureProvider.autoDispose
    .family<List<CategoryModel>, String>((ref, storeId) async {
  final dio = ref.watch(dioProvider);
  try {
    final response =
        await dio.get('${AppConstants.storeDetail}/$storeId/${AppConstants.categories}');
    final list = (response.data['categories'] ?? response.data) as List;
    return list.map((e) => CategoryModel.fromJson(e)).toList();
  } catch (_) {
    return [];
  }
});

final productsProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, String>((ref, storeId) async {
  final dio = ref.watch(dioProvider);
  try {
    final response =
        await dio.get('${AppConstants.storeDetail}/$storeId/${AppConstants.products}');
    final list = (response.data['products'] ?? response.data) as List;
    return list.map((e) => ProductModel.fromJson(e)).toList();
  } catch (_) {
    return [];
  }
});

final selectedCategoryProvider = StateProvider<String?>((ref) => null);

final searchQueryProvider = StateProvider<String>((ref) => '');

// ── Catalog Screen ─────────────────────────────────────────────────────────
class CatalogScreen extends ConsumerStatefulWidget {
  final String storeId;
  const CatalogScreen({super.key, required this.storeId});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final storeTheme = ref.watch(storeThemeProvider);
    final primaryColor = storeTheme?.primaryColor ?? AppConstants.darkAccent;
    final categoriesAsync = ref.watch(categoriesProvider(widget.storeId));
    final productsAsync = ref.watch(productsProvider(widget.storeId));
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final searchQuery = ref.watch(searchQueryProvider);

    return Scaffold(
      backgroundColor: AppConstants.lightBackground,
      appBar: AppBar(
        backgroundColor: AppConstants.lightBackground,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () {
            ref.read(storeThemeProvider.notifier).state = null;
            context.pop();
          },
        ),
        title: storeTheme != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: storeTheme.logoUrl,
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 32,
                        height: 32,
                        color: AppConstants.lightSurface,
                        child: Icon(Icons.store, size: 16, color: primaryColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    storeTheme.storeName,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.lightTextPrimary,
                    ),
                  ),
                ],
              )
            : const Text('Catalog'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => context.push('/scan-cart/${widget.storeId}'),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search Bar ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (v) =>
                  ref.read(searchQueryProvider.notifier).state = v,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: AppConstants.lightTextPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search,
                    color: AppConstants.lightTextSecondary, size: 20),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(searchQueryProvider.notifier).state = '';
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppConstants.lightSurface,
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppConstants.radiusSmall),
                  borderSide:
                      const BorderSide(color: AppConstants.lightBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppConstants.radiusSmall),
                  borderSide:
                      const BorderSide(color: AppConstants.lightBorder),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),

          // ── Category Chips ─────────────────────────────────────────────
          categoriesAsync.when(
            data: (categories) {
              if (categories.isEmpty) return const SizedBox.shrink();
              return SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: categories.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final isSelected = selectedCategory == null;
                      return _CategoryChip(
                        label: 'All',
                        isSelected: isSelected,
                        color: primaryColor,
                        onTap: () => ref
                            .read(selectedCategoryProvider.notifier)
                            .state = null,
                      );
                    }
                    final category = categories[index - 1];
                    final isSelected = selectedCategory == category.id;
                    return _CategoryChip(
                      label: category.name,
                      isSelected: isSelected,
                      color: primaryColor,
                      onTap: () => ref
                          .read(selectedCategoryProvider.notifier)
                          .state = category.id,
                    );
                  },
                ),
              );
            },
            loading: () => const SizedBox(height: 40),
            error: (_, __) => const SizedBox(height: 40),
          ),

          const SizedBox(height: 12),

          // ── Product Grid ───────────────────────────────────────────────
          Expanded(
            child: productsAsync.when(
              data: (products) {
                var filtered = products;

                // Filter by category
                if (selectedCategory != null) {
                  filtered = filtered
                      .where((p) => p.categoryId == selectedCategory)
                      .toList();
                }

                // Filter by search
                if (searchQuery.isNotEmpty) {
                  final query = searchQuery.toLowerCase();
                  filtered = filtered
                      .where(
                          (p) => p.name.toLowerCase().contains(query))
                      .toList();
                }

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      'No products found',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        color: AppConstants.lightTextSecondary,
                      ),
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => _ProductCard(
                    product: filtered[index],
                    primaryColor: primaryColor,
                    storeId: widget.storeId,
                  ),
                );
              },
              loading: () => _ProductGridShimmer(),
              error: (_, __) => const Center(
                child: Text('Failed to load products'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Category Chip ──────────────────────────────────────────────────────────
class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.animDuration,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : AppConstants.lightSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppConstants.lightBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppConstants.lightTextSecondary,
          ),
        ),
      ),
    );
  }
}

// ── Product Card ───────────────────────────────────────────────────────────
class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final Color primaryColor;
  final String storeId;

  const _ProductCard({
    required this.product,
    required this.primaryColor,
    required this.storeId,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/product/$storeId/${product.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppConstants.lightBackground,
          borderRadius: BorderRadius.circular(AppConstants.radiusCard),
          border: Border.all(color: AppConstants.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppConstants.radiusCard),
                ),
                child: product.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: product.imageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (_, __) => Container(
                          color: AppConstants.lightSurface,
                          child: const Center(
                            child: Icon(Icons.image_outlined,
                                color: AppConstants.lightBorder, size: 32),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: AppConstants.lightSurface,
                          child: const Center(
                            child: Icon(Icons.image_outlined,
                                color: AppConstants.lightBorder, size: 32),
                          ),
                        ),
                      )
                    : Container(
                        color: AppConstants.lightSurface,
                        child: const Center(
                          child: Icon(Icons.image_outlined,
                              color: AppConstants.lightBorder, size: 32),
                        ),
                      ),
              ),
            ),
            // Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.lightTextPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          Formatters.price(product.price),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: primaryColor,
                          ),
                        ),
                        // Stock indicator
                        if (product.isLowStock)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.amber,
                            ),
                          )
                        else if (product.isInStock)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF22C55E),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shimmer ────────────────────────────────────────────────────────────────
class _ProductGridShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppConstants.lightSurface,
      highlightColor: AppConstants.lightBackground,
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.72,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: AppConstants.lightSurface,
            borderRadius: BorderRadius.circular(AppConstants.radiusCard),
          ),
        ),
      ),
    );
  }
}
