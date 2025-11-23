import 'package:flutter/material.dart';
import 'center_material_db_helper.dart';
import 'main.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'dart:io';
import 'project_materials_db_helper.dart';

class NProjectPage extends StatefulWidget {
  final String projectName;

  const NProjectPage({super.key, required this.projectName});

  @override
  State<NProjectPage> createState() => _Material();
}

class _Material extends State<NProjectPage> {
  final String centralMaterialsDbName = "materials.db";
  late final String projectDbName;

  List<Map<String, dynamic>> materials = [];

  final nameFocusNode = FocusNode();

  // Move this here:
  List<Map<String, dynamic>> suggestions = [];
    static const Color kBackground = Color(0xFFEFF1F3);
    static const Color kSand =  Color(0xFFa11d33);
    static const Color kLilac = Color(0xFFe9ecef);
    static const Color kDarkBlue = Color(0xFF223843);
    static const Color kCoral = Color(0xFFe41e2d);


  @override
  void initState() {
    super.initState();
    projectDbName = "project_${widget.projectName}.db";
    _loadMaterials();
    nameFocusNode.addListener(() {
      if (!nameFocusNode.hasFocus) {
        suggestions = [];
        setState(() {});
      }
    });
  }

  // FIXED: Only show materials in the project, joined with central DB
  Future<void> _loadMaterials() async {
    final links = await ProjectMaterialsDbHelper.getAllProjectMaterials(projectDbName);
    List<Map<String, dynamic>> fullMats = [];
    for (final link in links) {
      final centralMat = await MaterialDbHelper.getMaterialById(link['material_id']);
      if (centralMat != null) {
        fullMats.add({
          ...centralMat,
          // Use min/max from project DB, not central
          'amount': link['amount'],
          'min_value': link['min_value'],
          'max_value': link['max_value'],
          'note': link['note'],
          'link_id': link['id'],
        });
      }
    }
    setState(() {
      materials = fullMats;
    });
  }

  Future<bool> _showDeleteMaterialDialog(BuildContext context, String materialName) async {
  final shouldDelete = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
            title: Text(
              'Delete Material',
              style: TextStyle(color: kDarkBlue),
            ),
            backgroundColor: kBackground,
            content: Text(
              'Are you sure you want to delete "$materialName"?',
              style: TextStyle(color: kDarkBlue),
            ),        
            actions: [
      TextButton(
        onPressed: () => Navigator.of(ctx).pop(false),
        child: const Text(
          'Cancel',
        style: TextStyle(color: kDarkBlue),),
      ),
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: kCoral,
        ),
        onPressed: () => Navigator.of(ctx).pop(true),
        child: const Text(
          'Delete',
        style: TextStyle(color: kBackground),),
      ),
    ],
  ),
  );
  return shouldDelete == true;
  }

  Future<void> _showAddMaterialDialog({Map<String, dynamic>? initialMat}) async {
    final nameController = TextEditingController(text: initialMat?['name'] ?? '');
    final minController = TextEditingController(text: initialMat?['min_value']?.toString() ?? '');
    final maxController = TextEditingController(text: initialMat?['max_value']?.toString() ?? '');
    final amountController = TextEditingController(text: initialMat?['amount']?.toString() ?? '');

    String? nameError, minError, maxError, amountError;
    File? pickedImage = initialMat != null && initialMat['imagePath'] != null && initialMat['imagePath'].toString().isNotEmpty
        ? File(initialMat['imagePath'])
        : null;

    List<Map<String, dynamic>> suggestions = [];
    Map<String, dynamic>? selectedSuggestion ;

    Future<void> _pickImage(BuildContext ctx, ImageSource source, void Function(void Function()) setState) async {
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

    Future<void> _pickFile(BuildContext ctx, void Function(void Function()) setState) async {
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

    Future<void> _fetchSuggestions(String query, void Function(void Function()) setState) async {
      if (query.isEmpty) {
        suggestions = [];
      } else {
        suggestions = await MaterialDbHelper.searchMaterials(query);
      }
      setState(() {});
    }

    void _fillFieldsFromSuggestion(Map<String, dynamic> suggestion, void Function(void Function()) setState) {
      selectedSuggestion = suggestion;
      nameController.text = suggestion['name'];
      minController.text = suggestion['min_value'].toString();
      maxController.text = suggestion['max_value'].toString();
      if (suggestion['imagePath'] != null && suggestion['imagePath'].toString().isNotEmpty) {
        pickedImage = File(suggestion['imagePath']);
      } else {
        pickedImage = null;
      }
      suggestions = [];
      setState(() {});
    }

    Widget _buildSuggestionsList(void Function(void Function()) setState) {
      final input = nameController.text.trim();
      return suggestions.isNotEmpty
          ? Container(
              constraints: BoxConstraints(maxHeight: 150),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: suggestions.length,
                separatorBuilder: (context, idx) => Divider(
                  color: Colors.grey[300],
                  height: 1,
                  thickness: 1,
                  indent: 12,
                  endIndent: 12,
                ),
                itemBuilder: (context, idx) {
                  final suggestion = suggestions[idx];
                  final name = suggestion['name'] ?? '';
                  final id = suggestion['id']?.toString() ?? '';
                  final matchIndex = name.toLowerCase().indexOf(input.toLowerCase());
                  return ListTile(
                    title: Row(
                      children: [
                        Expanded(
                          child: matchIndex >= 0 && input.isNotEmpty
                              ? RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: name.substring(0, matchIndex),
                                        style: TextStyle(color: kDarkBlue),
                                      ),
                                      TextSpan(
                                        text: name.substring(matchIndex, matchIndex + input.length),
                                        style: TextStyle(
                                          color: kSand,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      TextSpan(
                                        text: name.substring(matchIndex + input.length),
                                        style: TextStyle(color: kDarkBlue),
                                      ),
                                    ],
                                  ),
                                )
                              : Text(name),
                        ),
                        if (id.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 8.0),
                            child: Text(
                              'ID: $id',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ],
                    ),
                    onTap: () => _fillFieldsFromSuggestion(suggestion, setState),
                  );
                },
              ),
            )
          : SizedBox.shrink();
    }

    bool _validateMaterialInputs(void Function(void Function()) setState) {
      String? newNameError, newMinError, newMaxError, newAmountError;
      final name = nameController.text.trim();
      final minVal = num.tryParse(minController.text);
      final maxVal = num.tryParse(maxController.text);
      final amountval = int.tryParse(amountController.text);

      bool hasError = false;

      if (name.isEmpty) {
        newNameError = "Name should not be empty";
        hasError = true;
      }
      if (minVal == null) {
        newMinError = "Min value should be ≥ 0";
        hasError = true;
      } else if (minVal < 0) {
        newMinError = "Min value should be ≥ 0";
        hasError = true;
      } else if (minVal >= 10000000) {
        newMinError = "Maximum value exceeded";
        hasError = true;
      }
      if (maxVal == null) {
        newMaxError = "Max value should be ≥ 0";
        hasError = true;
      } else if (maxVal < 0) {
        newMaxError = "Max value should be ≥ 0";
        hasError = true;
      } else if (maxVal >= 10000000) {
        newMaxError = "Maximum value exceeded";
        hasError = true;
      }
      if (amountval == null) {
        newAmountError = "Amount should be greater than 0";
        hasError = true;
      } else if (amountval <= 0) {
        newAmountError = "Amount should be greater than 0";
        hasError = true;
      } else if (amountval >= 10000) {
        newAmountError = "Maximum value exceeded";
        hasError = true;
      }
      if (minVal != null && maxVal != null && minVal > maxVal) {
        newMinError = "Min value should be ≤ Max";
        newMaxError = "Max value should be ≥ Min";
        hasError = true;
      }

      setState(() {
        nameError = newNameError;
        minError = newMinError;
        maxError = newMaxError;
        amountError = newAmountError;
      });

      return !hasError;
    }

Future<void> _handleMaterialSubmit(
  BuildContext ctx,
  void Function(void Function()) setState,
  Map<String, dynamic>? initialMat,
  File? pickedImage,
  TextEditingController nameController,
  TextEditingController minController,
  TextEditingController maxController,
  TextEditingController amountController,
  Map<String, dynamic>? selectedSuggestion,
) async {
  final name = nameController.text.trim();
  final minVal = num.tryParse(minController.text);
  final maxVal = num.tryParse(maxController.text);
  final amountval = int.tryParse(amountController.text);

  int? materialIdToUse;

  // Helper to compare image paths
  String _imagePath(dynamic mat) => (mat?['imagePath'] ?? '').toString();

  // If editing an existing material in the project
  if (initialMat != null) {
    final origName = initialMat['name'] ?? '';
    final origImage = _imagePath(initialMat);

    // If name or image changed, create new material, remove old from project, add new to project
    if (name != origName || (pickedImage?.path ?? '') != origImage) {
      // Add new material to central DB
      materialIdToUse = await MaterialDbHelper.insertMaterial(
        name,
        minVal!,
        maxVal!,
        amountval!,
        imagePath: pickedImage?.path,
      );
      // Remove old material from project
      await ProjectMaterialsDbHelper.deleteProjectMaterial(
        projectDbName,
        initialMat['link_id'],
        initialMat['id'],
        ctx
      );
      // Add new material to project
        await ProjectMaterialsDbHelper.insertProjectMaterial(
          projectDbName,
          materialIdToUse,
          amountval,
          minVal,
          maxVal,
          context: ctx,
        );
      
    } else {
      // Only amount or prices changed, just update in project
      await ProjectMaterialsDbHelper.updateProjectMaterial(
        projectDbName,
        initialMat['link_id'],
        amountval!,
        minVal!,
        maxVal!,
        note: null,
        context: ctx,
        materialId: initialMat['id'],
      );
    }
  } else if (selectedSuggestion != null) {
    // Adding a material from suggestion
    final orig = selectedSuggestion;
    final origName = orig['name'] ?? '';
    final origImage = _imagePath(orig);

    if (name != origName || (pickedImage?.path ?? '') != origImage) {
      // Name or image changed, add new material to central DB
      await MaterialDbHelper.insertMaterial(
        name,
        minVal!,
        maxVal!,
        amountval!,
        imagePath: pickedImage?.path,
      );
      final allMats = await MaterialDbHelper.searchMaterials(name);
      if (allMats.isNotEmpty) {
        materialIdToUse = allMats.first['id'];
      }
      // Add new material to project
      if (materialIdToUse != null) {
        await ProjectMaterialsDbHelper.insertProjectMaterial(
          projectDbName,
          materialIdToUse,
          amountval,
          minVal,
          maxVal,
          context: ctx,
        );
      }
    } else {
      // Only amount or prices changed, use existing material id
      materialIdToUse = orig['id'];
      await ProjectMaterialsDbHelper.insertProjectMaterial(
        projectDbName,
        materialIdToUse!,
        amountval!,
        minVal!,
        maxVal!,
        context: ctx, // Pass context here
      );
    }
  } else {
     // Only add if all fields are filled and user pressed Add
  if (name.isNotEmpty && minVal != null && maxVal != null && amountval != null) {
    materialIdToUse = await MaterialDbHelper.insertMaterial(
      name,
      minVal,
      maxVal,
      amountval,
      imagePath: pickedImage?.path,
    );
    

      await ProjectMaterialsDbHelper.insertProjectMaterial(
        projectDbName,
        materialIdToUse,
        amountval,
        minVal,
        maxVal,
        context: ctx,
      );
    
  }
  }

  if (ctx.mounted) Navigator.of(ctx).pop();
  await _loadMaterials();
}  await showDialog(
    context: context,
    builder: (dialogContext) {
      final isPortrait = MediaQuery.of(dialogContext).orientation == Orientation.portrait;
      return Dialog(
        backgroundColor: kBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: FractionallySizedBox(
          widthFactor: 0.9,
          heightFactor: isPortrait ? 0.75 : 1,
          child: StatefulBuilder(
            builder: (ctx, setState) {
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
                                      title: Text('Camera',style: TextStyle(color: kDarkBlue),),
                                      onTap: () async {
                                        Navigator.of(sheetContext).pop();
                                        await _pickImage(ctx, ImageSource.camera, setState);
                                      },
                                    ),
                                    ListTile(
                                      leading: Icon(Icons.folder),
                                      title: Text('Files',style: TextStyle(color: kDarkBlue),),
                                      onTap: () async {
                                        Navigator.of(sheetContext).pop();
                                        await _pickFile(ctx, setState);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          child: Container(
                            height: MediaQuery.of(context).size.height * 0.3,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: kSand,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: kSand),
                            ),
                            child: pickedImage == null
                                ? Center(
                                    child: Icon(Icons.add_a_photo, size: 100, color: kBackground),
                                  )
                                : ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.file(
                                      pickedImage!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                    ),
                                  ),
                          ),
                        ),
                        SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                child: Column(
                                  children: [
                                    TextField(
                                      controller: nameController,
                                      focusNode: nameFocusNode,
                                      textAlign: TextAlign.right,
                                      decoration: InputDecoration(
                                        labelText: 'Material Name',
                                        hintText: 'Enter material name',
                                        border: OutlineInputBorder(),
                                        errorText: nameError,
                                      ),
                                      onChanged: (value) {
                                        selectedSuggestion = null;
                                        _fetchSuggestions(value, setState);
                                      },
                                      onEditingComplete: () {
                                        suggestions = [];
                                        setState(() {});
                                      },
                                    ),
                                    _buildSuggestionsList(setState),
                                  ],
                                ),
                              ),
                            )
                          ],
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 16.0, right: 5),
                                child: TextField(
                                  controller: minController,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.right,
                                  decoration: InputDecoration(
                                    labelText: 'Min Price',
                                    hintText: 'Min Price',
                                    border: OutlineInputBorder(),
                                    errorText: minError,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 16.0, left: 5),
                                child: TextField(
                                  controller: maxController,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.right,
                                  decoration: InputDecoration(
                                    labelText: 'Max Price',
                                    hintText: 'Max Price',
                                    border: OutlineInputBorder(),
                                    errorText: maxError,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                child: TextField(
                                  controller: amountController,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.right,
                                  decoration: InputDecoration(
                                    labelText: 'Amount',
                                    hintText: 'Enter amount',
                                    border: OutlineInputBorder(),
                                    errorText: amountError,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 24),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                          },
                            child: Text('Cancel',style: TextStyle(color: kDarkBlue),),
           ),
                        SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: kCoral),
                          onPressed: () async {
                            if (_validateMaterialInputs(setState)) {
                              await _handleMaterialSubmit(
                                ctx,
                                setState,
                                initialMat,
                                pickedImage,
                                nameController,
                                minController,
                                maxController,
                                amountController,
                                selectedSuggestion,
                              );
                            }
                          },
                            child: Text(initialMat == null ? 'Add' : 'Update',style: TextStyle(color: kBackground),),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ));
      },
    );
  }

  Future<void> _showMaterialDetailsDialog(Map<String, dynamic> mat) async {
    await showDialog(
      context: context,
      builder: (dialogContext) {
        final isPortrait = MediaQuery.of(dialogContext).orientation == Orientation.portrait;
        return Dialog(
          backgroundColor: kBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: FractionallySizedBox(
            widthFactor: 0.97,
            heightFactor: isPortrait ? 0.65 : 0.7,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      Container(
                        height: MediaQuery.of(context).size.height * 0.3,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: kSand,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: kSand),
                        ),
                        child: mat['imagePath'] != null && mat['imagePath'].toString().isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.file(
                                  File(mat['imagePath']),
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              )
                            : Center(
                                child: Icon(Icons.add_a_photo, size: 100, color: kBackground),
                              ),
                      ),
                      SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                 Text(
                                    "Material Name: ",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,color: kDarkBlue),
                                  ),
                                Expanded(
                                    child: Text(
                                      mat['name'] ?? '',
                                      style: TextStyle(fontSize: 14,color: kDarkBlue),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                   Text(
                                    "Price: ",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,color: kDarkBlue),
                                  ),
                                   Text(
                                    "${mat['min_value']} - ${mat['max_value']}",
                                    style: TextStyle(fontSize: 14,color: kDarkBlue),
                                  ),
                              ],
                            ),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                  Text(
                                    "Amount: ",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,color: kDarkBlue),
                                  ),
                                   Text(
                                    "${mat['amount']}",
                                    style: TextStyle(fontSize: 14,color: kDarkBlue),
                                  ),
                              ],
                            ),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                  Text(
                                    "Description: ",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kDarkBlue),
                                  ),
                                  Text(
                                    "Empty",
                                    style: TextStyle(fontSize: 16, color: kDarkBlue),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(backgroundColor: kCoral),
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                        },
                          child: Text('Close',style: TextStyle(color: kBackground),),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,##0.00');
    return Scaffold(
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
          widget.projectName,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontStyle: FontStyle.italic,
            fontSize: 22,
            color: kBackground,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          iconSize: 30.0,
          color: kBackground,
          onPressed: () {
            Navigator.pop(
              context,
              MaterialPageRoute(
                builder: (context) => MyApp(),
              ),
            );
          },
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 12.0),
            child: IconButton(
              iconSize: 30.0,
              onPressed: _showAddMaterialDialog,
              icon: const Icon(Icons.add), color: kBackground,
            ),
          )
        ],
      ),
      body: ListView.separated(
        scrollDirection: Axis.vertical,
        padding: EdgeInsets.all(8),
        shrinkWrap: true,
        physics: ClampingScrollPhysics(),
        itemCount: materials.length,
        separatorBuilder: (context, index) => const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Divider(
            color: Color.fromARGB(80, 0, 0, 0),
            thickness: 1,
            height: 20,
            indent: 0,
            endIndent: 0,
          ),
        ),
        itemBuilder: (context, index) {
          final mat = materials[index];
          return InkWell(
            child: Card(
              margin: EdgeInsets.all(0),
              color: kBackground,
              shadowColor: Color(0xff000000),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(12.0),
                        bottomLeft: Radius.circular(12.0)),
                    child: mat['imagePath'] != null && mat['imagePath'].toString().isNotEmpty
                        ? Image.file(
                            File(mat['imagePath']),
                            height: 150,
                            width: 175,
                            fit: BoxFit.cover,
                          )
                        : Center(child: Icon(Icons.add_a_photo, size: 40, color: kDarkBlue)),
                  ),
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start, // <-- changed from end to start
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Text(
                            mat['name'],
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontStyle: FontStyle.normal,
                              fontSize: 16,
                              color: kDarkBlue,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(0, 4, 0, 0),
                            child: Text(
                              "${formatter.format(mat['amount'])} Amount",
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontStyle: FontStyle.normal,
                                fontSize: 12,
                                color: kDarkBlue,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(0, 4, 0, 0),
                            child: Text(
                              "${formatter.format(mat['min_value'])} - ${formatter.format(mat['max_value'])} Price",
                              maxLines: 2,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontStyle: FontStyle.normal,
                                fontSize: 18,
                                color: kDarkBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(8),
                    child: PopupMenuButton<String>(
                      color: const Color.fromARGB(255, 255, 255, 255),
                      icon: Icon(Icons.more_vert, color: kCoral),
                      onSelected: (value) async {
                        if (value == 'change') {
                          await _showAddMaterialDialog(initialMat: mat);
                        } else if (value == 'delete') {
                          final shouldDelete = await _showDeleteMaterialDialog(context, mat['name']);
                          if (shouldDelete == true) {
                            await ProjectMaterialsDbHelper.deleteProjectMaterial(projectDbName, mat['link_id'], mat['id'],context);
                            await _loadMaterials();
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'change',
                          child: Text('Edit',style: TextStyle(color: kDarkBlue),),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete',style: TextStyle(color: kDarkBlue),),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            onLongPress: () async {
              final shouldDelete = await _showDeleteMaterialDialog(context, mat['name']);
              if (shouldDelete == true) {
                await ProjectMaterialsDbHelper.deleteProjectMaterial(projectDbName, mat['link_id'], mat['id'],context);
                await _loadMaterials();
              }
            },
            onTap: () async {
              await _showMaterialDetailsDialog(mat);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final results = await ProjectMaterialsDbHelper.calculateMaterials(projectDbName);
          final formatter = NumberFormat('#,##0.00');
          final minValue = formatter.format(results[0]);
          final maxValue = formatter.format(results[1]);

          final outerContext = context;
          if (!mounted) return;

            showDialog(
              context: outerContext,
              barrierColor: Colors.black.withAlpha(100),
              builder: (dialogContext) => Dialog(
                backgroundColor: kBackground,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Fake AppBar
                    Container(
                      decoration: BoxDecoration(
                        color: kCoral,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      width: double.infinity,
                      child: Center(
                        child: Text(
                          'Calculation Results',
                          style: TextStyle(
                            color: kBackground,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(
                        '${minValue.toString()} - ${maxValue.toString()}',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: kDarkBlue,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: TextButton(
                        style: TextButton.styleFrom(backgroundColor: kCoral),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: Text('OK', style: TextStyle(color: kBackground)),
                      ),
                    ),
                  ],
                ),
              ),
            );        
          },
        icon: Icon(Icons.calculate,color: kBackground,),
        label: Text('Calculate Total',style: TextStyle(color: kBackground),),
        backgroundColor: kCoral,
      ),
    );
  }
}