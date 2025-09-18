import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appDir = await getApplicationDocumentsDirectory();
  await Hive.initFlutter(appDir.path);
  await Hive.openBox('userBox');

  final dbPath = await getDatabasesPath();
  final path = join(dbPath, 'courses.db');

  final database = await openDatabase(
    path,
    version: 1,
    onCreate: (db, version) async {
      await db.execute(
        'CREATE TABLE courses(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, description TEXT)',
      );
    },
  );

  runApp(MyApp(database: database));
}

class MyApp extends StatelessWidget {
  final Database database;
  const MyApp({Key? key, required this.database}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'E-Learning Platform',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: AuthGate(database: database),
    );
  }
}

class AuthGate extends StatelessWidget {
  final Database database;
  const AuthGate({Key? key, required this.database}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final userBox = Hive.box('userBox');
    final loggedUser = userBox.get('username');

    if (loggedUser == null) {
      return LoginScreen(database: database);
    } else {
      return HomePage(database: database);
    }
  }
}

class LoginScreen extends StatefulWidget {
  final Database database;
  const LoginScreen({Key? key, required this.database}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userController = TextEditingController();
  final _userBox = Hive.box('userBox');

  void _login() {
    if (_formKey.currentState!.validate()) {
      final username = _userController.text.trim();
      _userBox.put('username', username);

      Navigator.pushReplacement(
        context as BuildContext,
        MaterialPageRoute(builder: (_) => HomePage(database: widget.database)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      body: Center(
        child: Card(
          elevation: 6,
          margin: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.school, size: 64, color: Colors.indigo),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _userController,
                    decoration: InputDecoration(
                      labelText: 'Usuario',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (val) =>
                        val!.isEmpty ? 'Ingresa un usuario' : null,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                      ),
                      child: Text('Entrar'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final Database database;
  const HomePage({Key? key, required this.database}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> _courses = [];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    final data = await widget.database.query('courses');
    setState(() {
      _courses = data;
    });
  }

  Future<void> _addCourse(String title, String desc) async {
    await widget.database.insert('courses', {
      'title': title,
      'description': desc,
    });
    _loadCourses();
  }

  void _showCourseDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context as BuildContext,
      builder: (_) => AlertDialog(
        title: Text('Nuevo Curso'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(labelText: 'Nombre del curso'),
            ),
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(labelText: 'Descripción'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context as BuildContext),
            child: Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.isNotEmpty && descCtrl.text.isNotEmpty) {
                _addCourse(titleCtrl.text, descCtrl.text);
                Navigator.pop(context as BuildContext);
              }
            },
            child: Text('Agregar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userBox = Hive.box('userBox');
    final user = userBox.get('username', defaultValue: 'Invitado');

    return Scaffold(
      appBar: AppBar(
        title: Text('Cursos de $user'),
        actions: [
          IconButton(
            onPressed: () {
              userBox.delete('username');
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => LoginScreen(database: widget.database),
                ),
                (route) => false,
              );
            },
            icon: Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCourseDialog,
        child: Icon(Icons.add),
      ),
      body: _courses.isEmpty
          ? Center(child: Text('No hay cursos registrados'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _courses.length,
              itemBuilder: (_, i) {
                final course = _courses[i];
                return Card(
                  child: ListTile(
                    title: Text(
                      course['title'],
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(course['description']),
                  ),
                );
              },
            ),
    );
  }
}
