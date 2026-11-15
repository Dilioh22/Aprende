import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/book.dart';

final bookRepositoryProvider =
    Provider<BookRepository>((_) => BookRepository());

final bookProvider = FutureProvider.family<Book, String>(
  (ref, id) => ref.watch(bookRepositoryProvider).load(id),
);
