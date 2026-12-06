class UserModel {
  String? name;
  String? id;
  String? phone;
  String? childEmail;
  String? parentEmail;
  UserModel({this.name,this.id, this.childEmail, this.parentEmail, this.phone});

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone': phone,
    'childEmail': childEmail,
    'id': id,
    'parentEmail': parentEmail,
  };
}
