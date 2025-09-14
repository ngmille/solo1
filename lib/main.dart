import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  int correct = 0;
  int total = 0;

  void updateCounts(bool isCorrect) {
    setState(() {
      total++;
      if (isCorrect) correct++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: FirstScreen(correct: correct, total: total, onAnswer: updateCounts),
    );
  }
}

// Screen where questions are asked
class FirstScreen extends StatefulWidget {
  final int correct;
  final int total;
  final Function(bool) onAnswer;

  const FirstScreen({
    super.key,
    required this.correct,
    required this.total,
    required this.onAnswer,
  });

  @override
  State<FirstScreen> createState() => _FirstScreenState();
}

class _FirstScreenState extends State<FirstScreen> {
  Map<String, dynamic>? question;
  bool isLoading = false;
  String? error;
  String? selected;
  List<String>? answers;
  Map<String, Widget?> icons = {};

  @override
  void initState() {
    super.initState();
    fetchQuestion();
  }

  Future<void> fetchQuestion() async {
    setState(() {
      isLoading = true;
      error = null;
      selected = null;
      answers = null;
      icons = {};
    });

    // Fetch a single question from the trivia api
    try {
      final response = await http.get(
        Uri.parse("https://the-trivia-api.com/api/questions?limit=1"),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)[0];
        setState(() {
          question = data;
          answers = [...data["incorrectAnswers"], data["correctAnswer"]]
            ..shuffle();
          for (var answer in answers!) {
            icons[answer] = null;
          }
          isLoading = false;
        });
      } else {
        setState(() {
          error = "Failed to load: ${response.statusCode}";
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = "Error: $e";
        isLoading = false;
      });
    }
  }

  // Get the background image based on the category of the question
  String getBackgroundImage(String? category) {
    const categoryImages = {
      "Music": "music.jpg",
      "Sport and Leisure": "sport_and_leisure.jpg",
      "Film & TV": "film_and_tv.jpg",
      "Arts & Literature": "arts_and_literature.jpg",
      "History": "history.jpg",
      "Society & Culture": "society_and_culture.jpg",
      "Science": "science.jpg",
      "Geography": "geography.jpg",
      "Food & Drink": "food_and_drink.jpg",
      "General Knowledge": "general_knowledge.jpg",
    };
    return "assets/images/${categoryImages[category] ?? "general_knowledge.jpg"}";
  }

  // Activated when an answer choice is selected
  void selectAnswer(String answer) {
    setState(() {
      selected = answer;
      for (var answer in answers!) {
        if (answer == question?["correctAnswer"]) {
          icons[answer] = Icon(Icons.check, color: Colors.green);
        } else if (answer == answer && answer != question!["correctAnswer"]) {
          icons[answer] = Icon(Icons.close, color: Colors.red);
        }
      }
    });
    widget.onAnswer(answer == question!["correctAnswer"]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Trivia Questions"), centerTitle: true),
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.2,
              child: Image.asset(
                getBackgroundImage(question?["category"]),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 20),

                  // Category information
                  Text("Category", style: TextStyle(fontSize: 20)),
                  Text(
                    question != null ? "${question!["category"]}" : "",
                    style: TextStyle(fontSize: 50, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 20),

                  // Question
                  Text(
                    question != null ? question!["question"] : "",
                    style: TextStyle(fontSize: 20),
                  ),
                  SizedBox(height: 40),

                  // Answer choices
                  if (answers != null && !isLoading)
                    ...answers!.map(
                      (answer) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: ElevatedButton(
                          style: ButtonStyle(
                            minimumSize: WidgetStateProperty.all(Size(50, 50)),
                          ),
                          onPressed: selected == null
                              ? () => selectAnswer(answer)
                              : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  answer,
                                  textAlign: TextAlign.left,
                                  style: TextStyle(color: Colors.black),
                                ),
                              ),
                              icons[answer] ?? SizedBox.shrink(),
                            ],
                          ),
                        ),
                      ),
                    )
                  // Empty answer choices for when the API hasn't loaded
                  else
                    ...List.generate(
                      4,
                      (_) => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: SizedBox(width: double.infinity, height: 50),
                      ),
                    ),
                  if (selected != null && !isLoading)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: ElevatedButton(
                        onPressed: isLoading ? null : fetchQuestion,
                        child: const Text(
                          "Next Question",
                          style: TextStyle(color: Colors.black),
                        ),
                      ),
                    )
                  else
                    SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),

      // the onPressed function for the answer choices
      floatingActionButton: FloatingActionButton(
        onPressed: isLoading
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      StatsScreen(correct: widget.correct, total: widget.total),
                ),
              ),
        tooltip: "View Stats",
        child: Icon(Icons.bar_chart),
      ),
    );
  }
}

// The second screen which contains the stats
class StatsScreen extends StatelessWidget {
  final int correct;
  final int total;

  const StatsScreen({super.key, required this.correct, required this.total});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Quiz Stats"), centerTitle: true),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Your Stats",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 20),
              Text(
                "Correct Answers: $correct",
                style: const TextStyle(fontSize: 20),
              ),
              Text(
                "Total Questions: $total",
                style: const TextStyle(fontSize: 20),
              ),
              Text(
                "Accuracy: ${total == 0 ? 0 : ((correct / total) * 100).toStringAsFixed(0)}%",
                style: TextStyle(fontSize: 20),
              ),
              SizedBox(height: 40),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Back to Quiz"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
