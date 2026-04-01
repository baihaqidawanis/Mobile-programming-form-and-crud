// models/note_database.dart
import 'package:crud_local_database_app/models/note.dart';
import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

class NoteDatabase extends ChangeNotifier {
  static late Isar isar;
  static bool _useMemoryStore = false;
  static int _nextWebId = 1;
  static final List<Note> _webNotes = [];

  // INIT
  static Future<void> initialize() async {
    if (kIsWeb) {
      // Isar 3.x in this project does not support web yet, so use memory store.
      _useMemoryStore = true;
      return;
    } else {
      final dir = await getApplicationDocumentsDirectory();
      isar = await Isar.open([NoteSchema], directory: dir.path);
    }
  }

  // list
  final List<Note> currentNotes = [];

  // create
  Future<void> addNote(String textFromUser) async {
    if (_useMemoryStore) {
      final newNote = Note()
        ..id = _nextWebId++
        ..text = textFromUser;
      _webNotes.add(newNote);
      await fetchNotes();
      return;
    }

    // create a new object
    final newNote = Note()..text = textFromUser;

    // save to db
    await isar.writeTxn(() => isar.notes.put(newNote));

    // re-read from db
    fetchNotes();
  }

  // read
  Future<void> fetchNotes() async {
    List<Note> fetchedNotes;

    if (_useMemoryStore) {
      fetchedNotes = List<Note>.from(_webNotes);
    } else {
      fetchedNotes = await isar.notes.where().findAll();
    }

    currentNotes.clear();
    currentNotes.addAll(fetchedNotes);
    notifyListeners();
  }

  // update
  Future<void> updateNote(int id, String newText) async {
    if (_useMemoryStore) {
      final index = _webNotes.indexWhere((note) => note.id == id);
      if (index != -1) {
        _webNotes[index].text = newText;
      }
      await fetchNotes();
      return;
    }

    final existingNote = await isar.notes.get(id);
    if (existingNote != null) {
      existingNote.text = newText;
      await isar.writeTxn(() => isar.notes.put(existingNote));
      await fetchNotes();
    }
  }

  // delete
  Future<void> deleteNote(int id) async {
    if (_useMemoryStore) {
      _webNotes.removeWhere((note) => note.id == id);
      await fetchNotes();
      return;
    }

    await isar.writeTxn(() => isar.notes.delete(id));
    await fetchNotes();
  }
}
