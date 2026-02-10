import 'package:flutter_test/flutter_test.dart';
import 'package:todo/models/task.dart';
import 'package:todo/services/search/task_search_service.dart';

void main() {
  group('TaskSearchService', () {
    late TaskSearchService service;
    late List<Task> tasks;

    setUp(() {
      service = TaskSearchService();
      tasks = [
        Task.create(title: 'Buy milk', description: 'From the grocery store', tags: ['shopping']),
        Task.create(title: 'Walk the dog', description: 'In the park'),
        Task.create(title: 'Finish project', tags: ['work', 'urgent']),
        Task.create(title: 'Call mom', priority: TaskPriority.high),
        Task.create(title: 'Read book', description: 'Science fiction'),
      ];
    });

    test('exact match returns correct task', () {
      final results = service.search(tasks, 'milk');
      expect(results.length, 1);
      expect(results.first.title, 'Buy milk');
    });

    test('partial match returns correct task', () {
      final results = service.search(tasks, 'walk');
      expect(results.length, 1);
      expect(results.first.title, 'Walk the dog');
    });

    test('fuzzy match handles typos', () {
      final results = service.search(tasks, 'projeckt'); // typo
      expect(results.length, 1);
      expect(results.first.title, 'Finish project');
    });

    test('searches description', () {
      final results = service.search(tasks, 'grocery');
      expect(results.length, 1);
      expect(results.first.title, 'Buy milk');
    });

    test('searches tags', () {
      final results = service.search(tasks, 'urgent');
      expect(results.length, 1);
      expect(results.first.title, 'Finish project');
    });

    test('empty query returns all tasks', () {
      final results = service.search(tasks, '');
      expect(results.length, tasks.length);
    });

    test('no match returns empty list', () {
      final results = service.search(tasks, 'xyz123');
      expect(results.isEmpty, true);
    });
  });
}
