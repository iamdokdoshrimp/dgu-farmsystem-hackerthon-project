import 'package:flutter/material.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key, required this.cats, required this.onCrisis});

  final List<String> cats;
  final VoidCallback onCrisis;

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('이야기하기'),
      ),
      body: const Center(
        child: Text('챗봇 준비 중'),
      ),
    );
  }
}
