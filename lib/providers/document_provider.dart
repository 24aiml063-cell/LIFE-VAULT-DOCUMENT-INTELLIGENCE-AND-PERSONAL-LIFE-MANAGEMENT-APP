import 'package:flutter/material.dart';
import '../models/document_model.dart';
import '../repositories/document_repository.dart';
import '../core/utils/date_utils.dart' as du;

enum DocumentLoadState { initial, loading, loaded, error }

class DocumentProvider extends ChangeNotifier {
  final DocumentRepository _repo;

  DocumentProvider({DocumentRepository? documentRepository})
      : _repo = documentRepository ?? DocumentRepository();

  DocumentLoadState _state = DocumentLoadState.initial;
  List<DocumentModel> _documents = [];
  List<DocumentModel> _filtered = [];
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _sortBy = 'date'; // 'date' | 'name' | 'expiry'

  Map<String, int> _stats = {
    'total': 0,
    'active': 0,
    'expiring_soon': 0,
    'expired': 0,
  };

  DocumentLoadState get state => _state;
  List<DocumentModel> get documents => _filtered;
  List<DocumentModel> get allDocuments => _documents;
  Map<String, int> get stats => _stats;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  String get sortBy => _sortBy;

  List<DocumentModel> get recentDocuments =>
      _documents.take(5).toList();

  List<DocumentModel> get expiringDocuments =>
      _documents.where((d) => d.expiryStatus == du.ExpiryStatus.expiringSoon).toList();

  List<DocumentModel> get expiredDocuments =>
      _documents.where((d) => d.expiryStatus == du.ExpiryStatus.expired).toList();

  Future<void> loadDocuments(int userId) async {
    _setState(DocumentLoadState.loading);
    try {
      _documents = await _repo.getDocumentsByUser(userId);
      _stats = await _repo.getDocumentStatsByUser(userId);
      _applyFilters();
      _setState(DocumentLoadState.loaded);
    } catch (e) {
      _setState(DocumentLoadState.error);
    }
  }

  Future<bool> addDocument(DocumentModel doc) async {
    try {
      final id = await _repo.addDocument(doc);
      final saved = doc.copyWith(id: id);
      _documents.insert(0, saved);
      await _refreshStats(doc.userId);
      _applyFilters();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateDocument(DocumentModel doc) async {
    try {
      await _repo.updateDocument(doc);
      final idx = _documents.indexWhere((d) => d.id == doc.id);
      if (idx != -1) _documents[idx] = doc;
      await _refreshStats(doc.userId);
      _applyFilters();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteDocument(int id, int userId) async {
    try {
      await _repo.softDeleteDocument(id);
      _documents.removeWhere((d) => d.id == id);
      await _refreshStats(userId);
      _applyFilters();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    _applyFilters();
    notifyListeners();
  }

  void setSortBy(String sort) {
    _sortBy = sort;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    var list = List<DocumentModel>.from(_documents);

    // Category filter
    if (_selectedCategory != 'All') {
      list = list.where((d) => d.category == _selectedCategory).toList();
    }

    // Search filter
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((d) {
        return d.name.toLowerCase().contains(q) ||
            d.category.toLowerCase().contains(q) ||
            (d.tags?.toLowerCase().contains(q) ?? false) ||
            (d.description?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    // Sort
    switch (_sortBy) {
      case 'name':
        list.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'expiry':
        list.sort((a, b) {
          if (a.expiryDate == null && b.expiryDate == null) return 0;
          if (a.expiryDate == null) return 1;
          if (b.expiryDate == null) return -1;
          return a.expiryDate!.compareTo(b.expiryDate!);
        });
        break;
      default: // 'date'
        list.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    }

    _filtered = list;
  }

  Future<void> _refreshStats(int userId) async {
    _stats = await _repo.getDocumentStatsByUser(userId);
  }

  void _setState(DocumentLoadState state) {
    _state = state;
    notifyListeners();
  }

  void clear() {
    _documents = [];
    _filtered = [];
    _stats = {'total': 0, 'active': 0, 'expiring_soon': 0, 'expired': 0};
    _searchQuery = '';
    _selectedCategory = 'All';
    _state = DocumentLoadState.initial;
    notifyListeners();
  }
}
