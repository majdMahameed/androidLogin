import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <-- Add this import
import 'package:flutter_application_archihelp/projects_db_helper.dart';
import 'show_project_page.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'welcome_screen.dart';
import 'package:google_sign_in/google_sign_in.dart';

void main() {
  runApp(const MyApp());
}
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Architecture Demo',
      home: const NHomePage(),
    );
  }
}
class NHomePage extends StatefulWidget {
  const NHomePage({super.key});

  @override
  State<NHomePage> createState() => _NHomePageState();
}

class _NHomePageState extends State<NHomePage> {
  List<Map<String, dynamic>> projects = [];
    static const Color kBackground = Color(0xFFEFF1F3);
    static const Color kSand =  Color(0xFFa11d33);
    static const Color kLilac = Color(0xFFf7f7ff);
    static const Color kDarkBlue = Color(0xFF223843);
    static const Color kCoral = Color(0xFFe41e2d);
  @override
  void initState() {
    super.initState();
    _loadProjects();
  }
  Future<void> _loadProjects() async {
    final data = await ProjectsDbHelper.getAllProjects();
    if (!mounted) return;
    setState(() {
      projects = data;
    });
  }

  Future<void> _showAddProjectDialog({Map<String, dynamic>? initialProject}) async {
    final nameController = TextEditingController(text: initialProject?['name'] ?? '');
    String? error;
    File? pickedImage = initialProject != null && initialProject['imagePath'] != null && initialProject['imagePath'].toString().isNotEmpty
        ? File(initialProject['imagePath'])
        : null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        final isPortrait = MediaQuery.of(dialogContext).orientation == Orientation.portrait;
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: kBackground,
          child: FractionallySizedBox(
            widthFactor: 0.9,
            heightFactor: isPortrait ? 0.55 : 0.7,
            child: StatefulBuilder(
              builder: (ctx, setState) {
                Future<void> pickImage(ImageSource source) async {
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: source);
                  if (picked != null) {
                    final cropped = await ImageCropper().cropImage(
                      sourcePath: picked.path,
                      aspectRatio: CropAspectRatio(ratioX: 1, ratioY: 1),
                      uiSettings: [
                        AndroidUiSettings(
                          toolbarTitle: 'Crop Image',
                          toolbarColor: kBackground,
                          toolbarWidgetColor: kDarkBlue,
                        ),
                        IOSUiSettings(
                          title: 'Crop Image',
                        ),
                      ],
                    );
                    if (cropped != null) {
                      setState(() {
                        pickedImage = File(cropped.path);
                      });
                    }
                  }
                }

                Future<void> pickFile() async {
                  final result = await FilePicker.platform.pickFiles(type: FileType.image);
                  if (result != null && result.files.single.path != null) {
                    final cropped = await ImageCropper().cropImage(
                      sourcePath: result.files.single.path!,
                      aspectRatio: CropAspectRatio(ratioX: 1, ratioY: 1),
                      uiSettings: [
                        AndroidUiSettings(
                          toolbarTitle: 'Crop Image',
                          toolbarColor: kBackground,
                          toolbarWidgetColor: kDarkBlue,
                        ),
                        IOSUiSettings(
                          title: 'Crop Image',
                        ),
                      ],
                    );
                    if (cropped != null) {
                      setState(() {
                        pickedImage = File(cropped.path);
                      });
                    }
                  }
                }

                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        children: [
                          GestureDetector(
                            onTap: () async {
                              showModalBottomSheet(
                                context: ctx,
                                builder: (sheetContext) => SafeArea(
                                  child: Wrap(
                                    children: [
                                      ListTile(
                                        leading: Icon(Icons.camera_alt),
                                        title: Text(
                                          'Camera',
                                          style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold),
                                        ),
                                        onTap: () async {
                                          Navigator.of(sheetContext).pop();
                                          await pickImage(ImageSource.camera);
                                        },
                                      ),
                                      ListTile(
                                        leading: Icon(Icons.folder),
                                        title: Text(
                                          'Files',
                                          style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold),
                                        ),
                                        onTap: () async {
                                          Navigator.of(sheetContext).pop();
                                          await pickFile();
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              height: 300,
                              margin: const EdgeInsets.only(top: 0, left: 0, right: 0, bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade400),
                              ),
                              child: pickedImage == null
                                  ? Center(
                                      child: Icon(Icons.add_a_photo, size: 40, color: Colors.grey[600]),
                                    )
                                  : Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(16),
                                          child: Image.file(
                                            pickedImage!,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24.0),
                            child: TextField(
                              controller: nameController,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                                style: TextStyle(color: kDarkBlue,fontWeight: FontWeight.bold),                              decoration: InputDecoration(
                                labelText: 'Project Name',
                                errorText: error,
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold),
                            ),
                          ),
                          SizedBox(width: 8),
                          ElevatedButton(
                            
                            onPressed: () async {
                              final name = nameController.text.trim();
                              if (name.isEmpty) {
                                setState(() => error = "השם לא יכול להיות ריק");
                                return;
                              }
                              if (initialProject == null) {
                                // Add new
                                error = await ProjectsDbHelper.insertProject(
                                  name,
                                  imagePath: pickedImage?.path,
                                );
                              } else {
                                // Update existing
                                error = await ProjectsDbHelper.updateProjectById(
                                  initialProject['id'],
                                  name,
                                  imagePath: pickedImage?.path,
                                );
                              }
                              if (error != null) {
                                setState(() => error = "כבר קיים פרויקט בשם הזה");
                                return;
                              }
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              await _loadProjects();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kCoral,
                            ),
                            child: Text(
                              initialProject == null ? 'Create' : 'Update',
                              style: TextStyle(color: kBackground, fontWeight: FontWeight.bold),
                            ),
                            
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildProjectTile(Map<String, dynamic> project) {
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final tileHeight = isLandscape ? 180.0 : 120.0;

    return InkWell(
      child: Card(
        color: kBackground,
        elevation: 20,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: SizedBox(
          height: tileHeight,
          child: Row(
            children: [
              Expanded(
                flex: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8),
                    bottomLeft: Radius.circular(8),
                  ),
                  child: project['imagePath'] != null && project['imagePath'].toString().isNotEmpty
                      ? Image.file(
                          File(project['imagePath']),
                          fit: BoxFit.cover,
                        )
                      : Center(child: Icon(Icons.add_a_photo, size: 40, color: kDarkBlue)),
                ),
              ),
              Expanded(
                flex: 1,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        project['name'],
                        textAlign: TextAlign.right,
                        maxLines: 5,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontStyle: FontStyle.normal,
                          fontSize: 16,
                          color: kDarkBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(3),
                child: PopupMenuButton<String>(
                  color: const Color.fromARGB(255, 255, 255, 255),
                  icon: Icon(Icons.more_vert, color: kCoral),
                  onSelected: (value) async {
                    if (value == 'change') {
                      await _showAddProjectDialog(initialProject: project);
                    } else if (value == 'delete') {
                      await _showDeleteProjectDialog(project);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'change',
                      child: Text(
                        'Edit',
                        style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold),
                      ),
                      
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NProjectPage(
              projectName: project['name'],
            ),
          ),
        );
      },
      onLongPress: () => _showDeleteProjectDialog(project),
    );
  }

  Future<void> _showDeleteProjectDialog(Map<String, dynamic> project) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Delete Project',
          style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold),
        ),
        backgroundColor: kBackground,
        content: Text(
          'Are you sure you want to delete the project "${project['name']}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: kDarkBlue, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kCoral
            ),
            child: const Text(
              'Delete',
              style: TextStyle(color: kBackground, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await ProjectsDbHelper.deleteProjectById(project['id'], context);
      await _loadProjects();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          await GoogleSignIn().signOut();
        }
      },
      child: Scaffold(
        backgroundColor: kBackground,
        appBar: AppBar(
          elevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: false,
          backgroundColor: kCoral,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          title: Text(
            "ArchiHelp",
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              fontSize: 26,
              letterSpacing: 2.0,
              color: kBackground,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.logout, color: kBackground),
              tooltip: 'Sign Out',
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                await GoogleSignIn().signOut();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => WelcomeScreen()),
                    (route) => false,
                  );
                }
              },
            ),
          ],
        ),
        body: Container(
          margin: EdgeInsets.all(0),
          padding: EdgeInsets.all(5),
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          decoration: BoxDecoration(
            color: kLilac,
            shape: BoxShape.rectangle,
            borderRadius: BorderRadius.zero,
            border: Border.all(color: kLilac, width: 1),
          ),
          child: ListView.separated(
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              return _buildProjectTile(project);
            },
            separatorBuilder: (context, index) => const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Divider(
                thickness: 0,
                height: 0,
                indent: 0,
                endIndent: 0,
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: kCoral,
          onPressed: _showAddProjectDialog,
          icon: const Icon(Icons.add, color: kBackground),
          label: const Text(
            'Create Project',
            style: TextStyle(color: kBackground, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
