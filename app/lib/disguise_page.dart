import 'package:flutter/material.dart';

import 'home_page.dart';

class DisguisePage extends StatelessWidget {
  const DisguisePage({super.key});

  @override
  Widget build(BuildContext context) {
    const List<({String time, String temp})> hourly = <({String time, String temp})>[
      (time: '지금', temp: '12°'),
      (time: '15시', temp: '14°'),
      (time: '18시', temp: '11°'),
      (time: '21시', temp: '9°'),
      (time: '00시', temp: '8°'),
      (time: '03시', temp: '7°'),
    ];

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[
                Color(0xFFBEE7FF),
                Color(0xFFE7F6FF),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    '서울',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A3B5D),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onLongPress: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (_) => const HomePage(),
                        ),
                        (Route<dynamic> route) => false,
                      );
                    },
                    child: const Text(
                      '12°',
                      style: TextStyle(
                        fontSize: 104,
                        height: 0.95,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF17324D),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '맑음',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF244A6B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '최고 15° 최저 6°',
                    style: TextStyle(
                      fontSize: 18,
                      color: Color(0xFF305B80),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECF8FF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFD4ECFA)),
                    ),
                    child: SizedBox(
                      height: 80,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        scrollDirection: Axis.horizontal,
                        itemCount: hourly.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (BuildContext context, int index) {
                          final ({String time, String temp}) slot = hourly[index];
                          return Container(
                            width: 70,
                            decoration: BoxDecoration(
                              color: const Color(0xFFDFF3FF),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  slot.time,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF3A6485),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  slot.temp,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF244A6B),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
