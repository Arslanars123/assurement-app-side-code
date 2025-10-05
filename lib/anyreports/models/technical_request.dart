class TechnicalRequest {
  final String? id;
  final String? item;
  final String? projectManager;
  final String? drawing;
  final String? profession;
  final String? buildingPart;
  final List<String>? selectedWorkers;
  final List<String>? pictures;
  final List<String>? pictureDescriptions;
  final List<String>? markPictures;
  final List<String>? markPictureDescriptions;
  final List<String>? markNumbers;
  final List<String>? annotatedPdfs;
  final List<String>? annotatedPdfImages;
  final String? createdAt;
  final String? companyId;
  final String? projectId;

  TechnicalRequest({
    this.id,
    this.item,
    this.projectManager,
    this.drawing,
    this.profession,
    this.buildingPart,
    this.selectedWorkers,
    this.pictures,
    this.pictureDescriptions,
    this.markPictures,
    this.markPictureDescriptions,
    this.markNumbers,
    this.annotatedPdfs,
    this.annotatedPdfImages,
    this.createdAt,
    this.companyId,
    this.projectId,
  });

  factory TechnicalRequest.fromJson(Map<String, dynamic> json) {
    return TechnicalRequest(
      id: json['_id'],
      item: json['item'],
      projectManager: json['projectManager']?['name'] ?? json['projectManager'],
      drawing: json['drawing']?['name'] ?? json['drawing'],
      profession: json['profession']?['name'] ?? json['profession'],
      buildingPart: json['buildingPart']?['name'] ?? json['buildingPart'],
      selectedWorkers: json['selectedWorkers'] != null
          ? List<String>.from(json['selectedWorkers'].map((w) => w['name'] ?? w))
          : null,
      pictures: json['pictures'] != null
          ? List<String>.from(json['pictures'])
          : null,
      pictureDescriptions: json['pictureDescriptions'] != null
          ? List<String>.from(json['pictureDescriptions'])
          : null,
      markPictures: json['markPictures'] != null
          ? List<String>.from(json['markPictures'])
          : null,
      markPictureDescriptions: json['markPictureDescriptions'] != null
          ? List<String>.from(json['markPictureDescriptions'])
          : null,
      markNumbers: json['markNumbers'] != null
          ? List<String>.from(json['markNumbers'])
          : null,
      annotatedPdfs: json['annotatedPdfs'] != null
          ? List<String>.from(json['annotatedPdfs'].map((p) => p['filename'] ?? p))
          : null,
      annotatedPdfImages: json['annotatedPdfImages'] != null
          ? List<String>.from(json['annotatedPdfImages'].map((p) => p['filename'] ?? p))
          : null,
      createdAt: json['created_at'],
      companyId: json['companyId'],
      projectId: json['projectId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'item': item,
      'projectManager': projectManager,
      'drawing': drawing,
      'profession': profession,
      'buildingPart': buildingPart,
      'selectedWorkers': selectedWorkers,
      'pictures': pictures,
      'pictureDescriptions': pictureDescriptions,
      'markPictures': markPictures,
      'markPictureDescriptions': markPictureDescriptions,
      'markNumbers': markNumbers,
      'annotatedPdfs': annotatedPdfs,
      'annotatedPdfImages': annotatedPdfImages,
      'companyId': companyId,
      'projectId': projectId,
    };
  }
} 