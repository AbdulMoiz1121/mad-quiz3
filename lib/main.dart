import 'dart:math';
import 'package:flutter/material.dart';

// A simple data model for a flashcard
class Flashcard {
  final String question;
  final String answer;
  bool isFlipped = false;

  Flashcard({required this.question, required this.answer});
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Flashcard App',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const FlashcardScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  // This GlobalKey is needed to animate the SliverAnimatedList
  final GlobalKey<SliverAnimatedListState> _listKey =
      GlobalKey<SliverAnimatedListState>();

  // This is our app's main state
  List<Flashcard> _quizCards = [];
  int _learnedCount = 0;

  @override
  void initState() {
    super.initState();
    // Load the initial set of flashcards when the app starts
    _loadInitialQuiz();
  }

  /// Generates a new dummy quiz set
  List<Flashcard> _generateNewQuizSet() {
    final random = Random();
    return List.generate(
      10,
      (index) => Flashcard(
        question: 'Question ${index + 1} (Set ${random.nextInt(100)})',
        answer: 'This is the answer for question ${index + 1}.',
      ),
    );
  }

  /// Loads the very first quiz without animation
  void _loadInitialQuiz() {
    setState(() {
      _quizCards = _generateNewQuizSet();
      _learnedCount = 0;
    });
  }

  /// 1. REFRESH: Pull-to-refresh action
  Future<void> _refreshQuiz() async {
    // Simulate a network delay
    await Future.delayed(const Duration(milliseconds: 500));

    // Get a new set of questions
    List<Flashcard> newQuizSet = _generateNewQuizSet();

    // Animate removing all old items
    for (int i = 0; i < _quizCards.length; i++) {
      // We don't need to await this, just fire them all off
      Future.delayed(Duration(milliseconds: i * 25), () {
        if (!mounted) return;
        // Check if the listKey is still valid
        if (_listKey.currentState != null) {
          final removedCard = _quizCards.removeAt(0);
          _listKey.currentState!.removeItem(
            0,
            (context, animation) => _buildRemovedCard(removedCard, animation),
            duration: const Duration(milliseconds: 200),
          );
        }
      });
    }

    // Wait for removal animations to finish
    await Future.delayed(Duration(milliseconds: _quizCards.length * 25 + 200));
    if (!mounted) return;

    // Reset the learned count
    setState(() {
      _learnedCount = 0;
    });

    // Animate adding all new items
    for (int i = 0; i < newQuizSet.length; i++) {
      await Future.delayed(const Duration(milliseconds: 50));
      if (!mounted) return;
      _quizCards.insert(i, newQuizSet[i]);
      _listKey.currentState?.insertItem(
        i,
        duration: const Duration(milliseconds: 200),
      );
    }
  }

  /// 2. ADD: Dynamically add a new card
  void _addNewCard() {
    final newIndex = _quizCards.isEmpty
        ? 0
        : 1; // Insert just below the first card
    final newCard = Flashcard(
      question: 'New Dynamic Question',
      answer: 'This was added with an animation!',
    );

    // Update our data source
    setState(() {
      _quizCards.insert(newIndex, newCard);
    });

    // Animate the list
    _listKey.currentState?.insertItem(
      newIndex,
      duration: const Duration(milliseconds: 300),
    );
  }

  /// 3. DISMISS: Mark a card as learned
  void _markAsLearned(int index) {
    // First, remove the card from our data source
    final removedCard = _quizCards.removeAt(index);

    // Then, animate the list
    // We pass a builder function to `removeItem` so it knows
    // *what* to animate out.
    _listKey.currentState?.removeItem(
      index,
      (context, animation) => _buildRemovedCard(removedCard, animation),
      duration: const Duration(milliseconds: 300),
    );

    // Finally, update the progress counter
    setState(() {
      _learnedCount++;
    });
  }

  /// 4. TAP: Toggle the card's 'flipped' state
  void _toggleCardFlip(int index) {
    setState(() {
      _quizCards[index].isFlipped = !_quizCards[index].isFlipped;
    });
  }

  /// Helper widget for the main list item
  Widget _buildCard(
    BuildContext context,
    int index,
    Animation<double> animation,
  ) {
    final card = _quizCards[index];

    return SizeTransition(
      sizeFactor: animation,
      child: Dismissible(
        // Each Dismissible needs a unique key
        key: UniqueKey(),
        direction: DismissDirection.endToStart,
        onDismissed: (direction) {
          _markAsLearned(index);
        },
        background: Container(
          color: Colors.green,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20.0),
          child: const Icon(Icons.check, color: Colors.white),
        ),
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 4,
          child: InkWell(
            onTap: () => _toggleCardFlip(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              // Animate the color change on flip
              color: card.isFlipped
                  ? Colors.blueGrey[700]
                  : Colors.blueGrey[800],
              height: 120,
              child: Center(
                child: ListTile(
                  title: Text(
                    card.isFlipped ? card.answer : card.question,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    card.isFlipped
                        ? 'Tap to see question'
                        : 'Tap to see answer',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Helper widget for the item being removed by Dismissible
  Widget _buildRemovedCard(Flashcard card, Animation<double> animation) {
    return SizeTransition(
      sizeFactor: animation,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: Colors.green[800],
        child: const SizedBox(
          height: 120,
          child: Center(
            child: Text(
              'Learned!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int totalCards = _quizCards.length + _learnedCount;

    return Scaffold(
      body: RefreshIndicator(
        // This widget handles the "Pull-to-Refresh"
        onRefresh: _refreshQuiz,
        child: CustomScrollView(
          slivers: [
            // This is the collapsible app bar
            SliverAppBar(
              expandedHeight: 150.0,
              floating: false,
              pinned: true,
              // This is the content that expands and collapses
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'Progress: $_learnedCount of $totalCards Learned',
                  style: const TextStyle(fontSize: 16),
                ),
                background: const FlutterLogo(), // Just a placeholder
              ),
            ),
            // This is the animated list
            SliverAnimatedList(
              key: _listKey,
              initialItemCount: _quizCards.length,
              itemBuilder: _buildCard,
            ),
            // A small spacer at the bottom
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
      // This button adds a new card
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewCard,
        tooltip: 'Add New Card',
        child: const Icon(Icons.add),
      ),
    );
  }
}
