import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(MyApp());
}

class UserData {
  String name;
  String age;
  String contact;

  UserData({required this.name, required this.age, required this.contact});

  Map<String, String> toMap() {
    return {
      'name': name,
      'age': age,
      'contact': contact,
    };
  }

  static UserData fromMap(Map<String, String> map) {
    return UserData(
      name: map['name'] ?? '',
      age: map['age'] ?? '',
      contact: map['contact'] ?? '',
    );
  }

  String toFileString() {
    return 'Name:$name\nAge:$age\nContact:$contact\n';
  }

  static UserData fromFileString(String content) {
    final lines = content.split('\n');
    String name = '', age = '', contact = '';
    for (var line in lines) {
      if (line.startsWith('Name:')) {
        name = line.replaceFirst('Name:', '');
      } else if (line.startsWith('Age:')) {
        age = line.replaceFirst('Age:', '');
      } else if (line.startsWith('Contact:')) {
        contact = line.replaceFirst('Contact:', '');
      }
    }
    return UserData(name: name, age: age, contact: contact);
  }
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _contactController = TextEditingController();

  String _loadedData = "Нет сохранённых данных";

  // Только на НЕ web платформах
  Future<File> _getLocalFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/userdata.txt');
  }

  Future<void> _saveToSharedPreferences() async {
    if (!_formKey.currentState!.validate()) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', _nameController.text);
    await prefs.setString('age', _ageController.text);
    await prefs.setString('contact', _contactController.text);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Сохранено в SharedPreferences')),
    );
  }

  Future<void> _loadFromSharedPreferences() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? name = prefs.getString('name');
    String? age = prefs.getString('age');
    String? contact = prefs.getString('contact');

    if (name != null && age != null && contact != null) {
      setState(() {
        _nameController.text = name;
        _ageController.text = age;
        _contactController.text = contact;
        _loadedData = 'Из SharedPreferences:\nИмя: $name\nВозраст: $age\nКонтакт: $contact';
      });
    } else {
      setState(() {
        _loadedData = "Нет данных в SharedPreferences";
      });
    }
  }

  Future<void> _saveToFile() async {
    if (kIsWeb) {
      // На Web не поддерживается файловая система
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Сохранение в файл недоступно в Web')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    File file = await _getLocalFile();
    UserData userData = UserData(
      name: _nameController.text,
      age: _ageController.text,
      contact: _contactController.text,
    );
    await file.writeAsString(userData.toFileString());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Сохранено в файл')),
    );
  }

  Future<void> _loadFromFile() async {
    if (kIsWeb) {
      setState(() {
        _loadedData = "Загрузка из файла недоступна в Web";
      });
      return;
    }

    try {
      File file = await _getLocalFile();
      String content = await file.readAsString();

      UserData userData = UserData.fromFileString(content);
      setState(() {
        _nameController.text = userData.name;
        _ageController.text = userData.age;
        _contactController.text = userData.contact;
        _loadedData = 'Из файла:\nИмя: ${userData.name}\nВозраст: ${userData.age}\nКонтакт: ${userData.contact}';
      });
    } catch (e) {
      setState(() {
        _loadedData = "Файл не найден или ошибка чтения";
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadFromSharedPreferences(); // Загружаем при запуске
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'User Data App',
      home: Scaffold(
        appBar: AppBar(
          title: Text('User Data App'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(labelText: 'Имя'),
                        validator: (value) =>
                        value == null || value.isEmpty ? 'Введите имя' : null,
                      ),
                      TextFormField(
                        controller: _ageController,
                        decoration: InputDecoration(labelText: 'Возраст'),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Введите возраст';
                          if (int.tryParse(value) == null) return 'Возраст должен быть числом';
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: _contactController,
                        decoration: InputDecoration(labelText: 'Контакт'),
                        validator: (value) =>
                        value == null || value.isEmpty ? 'Введите контакт' : null,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton(
                      onPressed: _saveToSharedPreferences,
                      child: Text('Сохранить в SharedPreferences'),
                    ),
                    ElevatedButton(
                      onPressed: _loadFromSharedPreferences,
                      child: Text('Загрузить из SharedPreferences'),
                    ),
                    ElevatedButton(
                      onPressed: _saveToFile,
                      child: Text('Сохранить в файл'),
                    ),
                    ElevatedButton(
                      onPressed: _loadFromFile,
                      child: Text('Загрузить из файла'),
                    ),
                  ],
                ),
                SizedBox(height: 30),
                Text(
                  'Сохранённые данные:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.all(12),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(_loadedData),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
