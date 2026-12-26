import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/costing/domain/purchase_details.dart';
import '../features/recipes/domain/recipe_details.dart';
import '../features/schedule/domain/order_details.dart';
import 'database/database.dart';

// Live lists shared by all modules; each updates itself when the database changes.

final customersProvider = StreamProvider<List<Customer>>(
    (ref) => ref.watch(databaseProvider).customerDao.watchAll());

final productsProvider = StreamProvider<List<Product>>(
    (ref) => ref.watch(databaseProvider).productDao.watchAll());

final ordersProvider = StreamProvider<List<OrderDetails>>(
    (ref) => ref.watch(databaseProvider).orderDao.watchAll());

final recipesProvider = StreamProvider<List<RecipeDetails>>(
    (ref) => ref.watch(databaseProvider).recipeDao.watchAll());

final purchaseListsProvider = StreamProvider<List<PurchaseDetails>>(
    (ref) => ref.watch(databaseProvider).purchaseDao.watchAll());
