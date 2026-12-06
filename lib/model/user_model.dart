class UserModel {
  String? name;
  String? id;
  String? phone;
  String? childEmail;
  String? guardianEmail;
  UserModel({this.name,this.id, this.childEmail, this.guardianEmail, this.phone});

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone': phone,
    'childEmail': childEmail,
    'id': id,
    'guardianEmail': guardianEmail,
  };
}
