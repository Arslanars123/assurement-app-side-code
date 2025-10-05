import 'dart:io';

class StaticReport {
  final String id;
  final String dsGroupId;
  final String subjectMatterId;
  final String itemId;
  final String controlOf;
  final String subject;
  final String constructionPart;
  final String basis;
  final String controlMethod;
  final double extent;
  final String acceptanceCriteria;
  final String time;
  final String selfControl;
  final String independentInspection;
  final String thirdPartyInspection;
  final String? approvedDate;
  final String? comment;
  final String? controlPlan;
  final bool isSubmitted;
  final Map<String, dynamic>? profession;
  final Map<String, dynamic>? projectManager;
  final String? selectedDate;

  StaticReport({
    required this.id,
    required this.dsGroupId,
    required this.subjectMatterId,
    required this.itemId,
    required this.controlOf,
    required this.subject,
    required this.constructionPart,
    required this.basis,
    required this.controlMethod,
    required this.extent,
    required this.acceptanceCriteria,
    required this.time,
    required this.selfControl,
    required this.independentInspection,
    required this.thirdPartyInspection,
    this.approvedDate,
    this.comment,
    this.controlPlan,
    this.isSubmitted = false,
    this.profession,
    this.projectManager,
    this.selectedDate,
  });

  factory StaticReport.fromJson(Map<String, dynamic> json) {
    return StaticReport(
      id: json['_id'] ?? '',
      dsGroupId: json['DS_GroupId'] ?? '',
      subjectMatterId: json['SubjectMatterId'] ?? '',
      itemId: json['ItemId'] ?? '',
      controlOf: json['Contol of'] ?? '',
      subject: json['Subject'] ?? '',
      constructionPart: json['Construction part'] ?? '',
      basis: json['Basis'] ?? '',
      controlMethod: json['Control methode'] ?? '',
      extent: (json['extent'] ?? 0).toDouble(),
      acceptanceCriteria: json['Acceptance criteria'] ?? '',
      time: json['Time'] ?? '',
      selfControl: json['Self                 control'] ?? '',
      independentInspection: json['Independent      inspektion'] ?? '',
      thirdPartyInspection: json['3rd party inspection'] ?? '',
      approvedDate: json['approvedDate'],
      comment: json['comment'],
      controlPlan: json['controlPlan'],
      isSubmitted: json['isSubmitted'] ?? false,
      profession: json['profession'],
      projectManager: json['projectManager'],
      selectedDate: json['selectedDate'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'DS_GroupId': dsGroupId,
      'SubjectMatterId': subjectMatterId,
      'ItemId': itemId,
      'Contol of': controlOf,
      'Subject': subject,
      'Construction part': constructionPart,
      'Basis': basis,
      'Control methode': controlMethod,
      'extent': extent,
      'Acceptance criteria': acceptanceCriteria,
      'Time': time,
      'Self                 control': selfControl,
      'Independent      inspektion': independentInspection,
      '3rd party inspection': thirdPartyInspection,
      'approvedDate': approvedDate,
      'comment': comment,
      'controlPlan': controlPlan,
      'isSubmitted': isSubmitted,
      'profession': profession,
      'projectManager': projectManager,
      'selectedDate': selectedDate,
    };
  }
}

class StaticReportEntry {
  final String id;
  final String projectId;
  final String staticReportId;
  final String professionId;
  final Map<String, dynamic> profession;
  final Map<String, dynamic> user;
  final Map<String, dynamic>? independentController;
  final String controlPlan;
  final String comment;
  final String date;
  final Map<String, dynamic> drawing;
  final List<Map<String, dynamic>> annotatedPdfs;
  final List<Map<String, dynamic>> mainPictures;
  final List<Map<String, dynamic>> markPictures;
  final bool isSubmitted;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String submissionCreatedDate;
  final String? companyId;
  final String projectName;
  final String professionKey;
  final String professionName;
  final Map<String, dynamic>? staticReportItem;

  StaticReportEntry({
    required this.id,
    required this.projectId,
    required this.staticReportId,
    required this.professionId,
    required this.profession,
    required this.user,
    this.independentController,
    required this.controlPlan,
    required this.comment,
    required this.date,
    required this.drawing,
    required this.annotatedPdfs,
    required this.mainPictures,
    required this.markPictures,
    required this.isSubmitted,
    required this.createdAt,
    required this.updatedAt,
    required this.submissionCreatedDate,
    this.companyId,
    required this.projectName,
    required this.professionKey,
    required this.professionName,
    this.staticReportItem,
  });

  factory StaticReportEntry.fromJson(Map<String, dynamic> json) {
    return StaticReportEntry(
      id: json['_id'] ?? '',
      projectId: json['projectId'] ?? '',
      staticReportId: json['staticReportId'] ?? '',
      professionId: json['professionId'] ?? '',
      profession: json['profession'] ?? {},
      user: json['user'] ?? {},
      independentController: json['independentController'],
      controlPlan: json['controlPlan'] ?? '',
      comment: json['comment'] ?? '',
      date: json['date'] ?? '',
      drawing: json['drawing'] ?? {},
      annotatedPdfs: List<Map<String, dynamic>>.from(json['annotatedPdfs'] ?? []),
      mainPictures: List<Map<String, dynamic>>.from(json['mainPictures'] ?? []),
      markPictures: List<Map<String, dynamic>>.from(json['markPictures'] ?? []),
      isSubmitted: json['isSubmitted'] ?? false,
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updatedAt'] ?? DateTime.now().toIso8601String()),
      submissionCreatedDate: json['submissionCreatedDate'] ?? '',
      companyId: json['companyId'],
      projectName: json['projectName'] ?? '',
      professionKey: json['professionKey'] ?? '',
      professionName: json['professionName'] ?? '',
      staticReportItem: json['staticReportItem'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'projectId': projectId,
      'staticReportId': staticReportId,
      'professionId': professionId,
      'profession': profession,
      'user': user,
      'independentController': independentController,
      'controlPlan': controlPlan,
      'comment': comment,
      'date': date,
      'drawing': drawing,
      'annotatedPdfs': annotatedPdfs,
      'mainPictures': mainPictures,
      'markPictures': markPictures,
      'isSubmitted': isSubmitted,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'submissionCreatedDate': submissionCreatedDate,
      'companyId': companyId,
      'projectName': projectName,
      'professionKey': professionKey,
      'professionName': professionName,
      'staticReportItem': staticReportItem,
    };
  }
}

class PictureObject {
  final File? file;
  final String? existingFilename;
  final String description;
  final String createdDate;
  final int? markNumber;

  PictureObject({
    this.file,
    this.existingFilename,
    required this.description,
    required this.createdDate,
    this.markNumber,
  });
}

class Drawing {
  final String id;
  final String name;
  final String? stored;
  final String? original;
  final List<Drawing>? childDrawings;
  final List<Drawing>? mainDrawings;

  Drawing({
    required this.id,
    required this.name,
    this.stored,
    this.original,
    this.childDrawings,
    this.mainDrawings,
  });

  factory Drawing.fromJson(Map<String, dynamic> json) {
    return Drawing(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      stored: json['stored'],
      original: json['original'],
      childDrawings: json['childDrawings'] != null 
          ? List<Drawing>.from(json['childDrawings'].map((x) => Drawing.fromJson(x))) 
          : null,
      mainDrawings: json['mainDrawings'] != null 
          ? List<Drawing>.from(json['mainDrawings'].map((x) => Drawing.fromJson(x))) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'stored': stored,
      'original': original,
      'childDrawings': childDrawings?.map((x) => x.toJson()).toList(),
      'mainDrawings': mainDrawings?.map((x) => x.toJson()).toList(),
    };
  }
}

class User {
  final String id;
  final String name;
  final String username;
  final String role;

  User({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      username: json['username'] ?? '',
      role: json['role'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'username': username,
      'role': role,
    };
  }
} 