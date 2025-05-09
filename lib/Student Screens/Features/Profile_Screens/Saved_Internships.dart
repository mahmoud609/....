import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Added Riverpod for state management
import '../../details/internship_details_screen.dart';

// Provider for saved internships
final savedInternshipsProvider = StateNotifierProvider<SavedInternshipsNotifier, SavedInternshipsState>((ref) {
  return SavedInternshipsNotifier();
});

// State class for saved internships
class SavedInternshipsState {
  final List<Map<String, dynamic>> internships;
  final bool isLoading;
  final String? errorMessage;

  SavedInternshipsState({
    required this.internships,
    required this.isLoading,
    this.errorMessage,
  });

  SavedInternshipsState copyWith({
    List<Map<String, dynamic>>? internships,
    bool? isLoading,
    String? errorMessage,
  }) {
    return SavedInternshipsState(
      internships: internships ?? this.internships,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

// State notifier for saved internships
class SavedInternshipsNotifier extends StateNotifier<SavedInternshipsState> {
  SavedInternshipsNotifier()
      : super(SavedInternshipsState(internships: [], isLoading: true));

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> fetchSavedInternships() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        state = state.copyWith(isLoading: false, errorMessage: 'Not logged in');
        return;
      }

      final snapshot = await _firestore
          .collection('Saved_Internships')
          .where('userId', isEqualTo: user.uid)
          .get();

      List<Map<String, dynamic>> tempList = [];

      for (var doc in snapshot.docs) {
        String internshipId = doc['internshipId'];
        var internshipDoc =
        await _firestore.collection('interns').doc(internshipId).get();
        if (internshipDoc.exists) {
          var data = internshipDoc.data()!;
          data['id'] = internshipId;
          data['savedDocId'] = doc.id;
          tempList.add(data);
        }
      }

      state = state.copyWith(internships: tempList, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Error fetching internships: $e');
    }
  }

  Future<void> deleteSavedInternship(String savedDocId) async {
    try {
      await _firestore.collection('Saved_Internships').doc(savedDocId).delete();

      // Update state to remove the deleted internship
      final updatedInternships = state.internships
          .where((internship) => internship['savedDocId'] != savedDocId)
          .toList();

      state = state.copyWith(internships: updatedInternships);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Error deleting internship: $e');
    }
  }
}

class SavedInternshipScreen extends ConsumerStatefulWidget {
  const SavedInternshipScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<SavedInternshipScreen> createState() => _SavedInternshipScreenState();
}

class _SavedInternshipScreenState extends ConsumerState<SavedInternshipScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch saved internships when the screen initializes
    Future.microtask(() => ref.read(savedInternshipsProvider.notifier).fetchSavedInternships());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(savedInternshipsProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2252A1)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          "Saved Internships",
          style: TextStyle(
            color: Color(0xFF2252A1),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: state.isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF2252A1),
        ),
      )
          : _buildBody(state),
    );
  }

  Widget _buildBody(SavedInternshipsState state) {
    if (state.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              state.errorMessage!,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.read(savedInternshipsProvider.notifier).fetchSavedInternships(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2252A1),
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    if (state.internships.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_border, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              "No saved internships yet",
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Your bookmarked internships will appear here",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: state.internships.length,
      itemBuilder: (context, index) {
        return InternshipCard(
          internship: state.internships[index],
          onDelete: (savedDocId) => ref.read(savedInternshipsProvider.notifier).deleteSavedInternship(savedDocId),
        );
      },
    );
  }
}

class InternshipCard extends StatelessWidget {
  final Map<String, dynamic> internship;
  final Function(String) onDelete;

  const InternshipCard({
    Key? key,
    required this.internship,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.blue.shade100, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Company logo or placeholder
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _getCompanyInitials(internship["company"] ?? "Unknown"),
                    style: TextStyle(
                      color: Colors.blue.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        internship["title"] ?? "Unknown Position",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        internship["company"] ?? "Unknown Company",
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 16, color: Colors.grey.shade600),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              internship["location"] ?? "Remote",
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                // Date info if available
                if (internship["postedDate"] != null) ...[
                  Icon(Icons.calendar_today_outlined,
                      size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    internship["postedDate"] ?? "Unknown date",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
                // Stipend info if available
                if (internship["stipend"] != null) ...[
                  Icon(Icons.attach_money,
                      size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    internship["stipend"] ?? "",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                ],
                const Spacer(),
              ],
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => InternshipDetailsScreen(
                            internshipData: internship,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2252A1),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text("View Details"),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: () => _confirmDelete(context),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.red.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: Icon(Icons.delete_outline, color: Colors.red.shade700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Internship'),
        content: const Text('Are you sure you want to remove this internship from your saved list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onDelete(internship['savedDocId']);
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  String _getCompanyInitials(String companyName) {
    if (companyName.isEmpty) return "?";

    final words = companyName.split(' ');
    if (words.length == 1) {
      return words[0][0].toUpperCase();
    }

    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }
}