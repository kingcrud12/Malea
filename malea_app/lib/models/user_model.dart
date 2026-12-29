class UserModel {
  final String uid;
  final String email;
  final String firstname;
  final String lastname;
  final String? pseudo;
  final String? photoUrl;
  final String? phoneNumber;
  final String? gender;
  final int? age;

  UserModel({
    required this.uid,
    required this.email,
    required this.firstname,
    required this.lastname,
    this.pseudo,
    this.photoUrl,
    this.phoneNumber,
    this.gender,
    this.age,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'firstname': firstname,
      'lastname': lastname,
      'pseudo': pseudo,
      'photoUrl': photoUrl,
      'phoneNumber': phoneNumber,
      'gender': gender,
      'age': age,
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  // Create a UserModel from a Firestore document
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      firstname: map['firstname'] ?? '',
      lastname: map['lastname'] ?? '',
      pseudo: map['pseudo'],
      photoUrl: map['photoUrl'],
      phoneNumber: map['phoneNumber'],
      gender: map['gender'],
      age: map['age'],
    );
  }

  // Helper to get the full name
  String get fullName => '$firstname $lastname';
}
