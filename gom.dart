import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';

void main() {
  runApp(PrayerApp());
}

class PrayerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'برنامج قضاء الصلوات',

      theme: ThemeData(primarySwatch: Colors.blue),
      home: PrayerHomePage(),
    );
  }
}

class PrayerHomePage extends StatefulWidget {
  @override
  _PrayerHomePageState createState() => _PrayerHomePageState();
}

class _PrayerHomePageState extends State<PrayerHomePage> {
  String gender = "ذكر";
  DateTime? birthDate;
  int prayedYears = 0;
  int planYears = 0;

  int totalYears = 0;
  int requiredYears = 0;
  int taklifAge = 0;
  int ageYears = 0;
  int requiredDays = 0;
  int dailyPrayersPlan = 0;

  Map<String, bool> monthlyPlan = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      gender = prefs.getString("gender") ?? "ذكر";
      prayedYears = prefs.getInt("prayedYears") ?? 0;
      planYears = prefs.getInt("planYears") ?? 0;
      requiredDays = prefs.getInt("requiredDays") ?? 0;
      dailyPrayersPlan = prefs.getInt("dailyPrayersPlan") ?? 0;
      String? birth = prefs.getString("birthDate");
      if (birth != null) {
        birthDate = DateTime.parse(birth);
      }
      monthlyPlan = Map<String, bool>.from(
          prefs.getStringList("monthlyPlan")?.asMap().map((i, e) => MapEntry(e, true)) ?? {});
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString("gender", gender);
    prefs.setInt("prayedYears", prayedYears);
    prefs.setInt("planYears", planYears);
    prefs.setInt("requiredDays", requiredDays);
    prefs.setInt("dailyPrayersPlan", dailyPrayersPlan);
    if (birthDate != null) {
      prefs.setString("birthDate", birthDate!.toIso8601String());
    }
    prefs.setStringList("monthlyPlan", monthlyPlan.keys.toList());
  }

  void _calculate() {
    if (birthDate == null) return;

    taklifAge = (gender == "ذكر") ? 15 : 9;
    ageYears = DateTime.now().year - birthDate!.year;
    totalYears = max(0, ageYears - taklifAge);
    requiredYears = max(0, totalYears - prayedYears);

    // كل سنة فيها 365 يوم × 5 فروض
    int totalRequiredPrayers = requiredYears * 365 * 5;

    // إذا المستخدم اختار عدد سنوات للقضاء، نحسب الخطة اليومية
    if (planYears > 0) {
      int totalPlanDays = planYears * 365;
      dailyPrayersPlan = (totalRequiredPrayers / totalPlanDays).ceil();
    }

    requiredDays = requiredYears * 365; // عدد الأيام المطلوب قضاؤها

    _saveData();
    setState(() {});
  }

  void _reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    setState(() {
      gender = "ذكر";
      birthDate = null;
      prayedYears = 0;
      planYears = 0;
      totalYears = 0;
      requiredYears = 0;
      taklifAge = 0;
      ageYears = 0;
      requiredDays = 0;
      dailyPrayersPlan = 0;
      monthlyPlan.clear();
    });
  }

  Map<String, int> _distributePrayers() {
    // توزيع متساوي تماماً بين الصلوات الخمس
    int perPrayer = (dailyPrayersPlan / 5).floor();

    Map<String, int> distribution = {
      "الصبح": perPrayer,
      "الظهر": perPrayer,
      "العصر": perPrayer,
      "المغرب": perPrayer,
      "العشاء": perPrayer,
    };

    return distribution;
  }

  List<Widget> _buildMonthlyPlan() {
    DateTime now = DateTime.now();
    int daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    return List.generate(daysInMonth, (index) {
      String dayKey = "${now.year}-${now.month}-${index + 1}";
      bool done = monthlyPlan[dayKey] ?? false;

      return GestureDetector(
        onTap: () {
          setState(() {
            if (!(monthlyPlan[dayKey] ?? false)) {
              requiredDays = max(0, requiredDays - 1); // ينقص يوم من الطلب
            }
            monthlyPlan[dayKey] = !(monthlyPlan[dayKey] ?? false);
            _saveData();
          });
        },
        child: Container(
          margin: EdgeInsets.all(4),
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: done ? Colors.green : Colors.grey[300],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Text("اليوم ${index + 1}"),
              Text("الفروض اليومية: $dailyPrayersPlan"),
              if (done) Icon(Icons.check, color: Colors.white),
            ],
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("برنامج قضاء الصلوات")),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButton<String>(
              value: gender,
              items: ["ذكر", "أنثى"].map((g) {
                return DropdownMenuItem(value: g, child: Text(g));
              }).toList(),
              onChanged: (val) {
                setState(() => gender = val!);
              },
            ),
            ElevatedButton(
              onPressed: () async {
                DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime(2000),
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() => birthDate = picked);
                }
              },
              child: Text("اختر تاريخ الميلاد"),
            ),
            TextField(
              decoration: InputDecoration(labelText: "عدد السنوات المصلى"),
              keyboardType: TextInputType.number,
              onChanged: (val) => prayedYears = int.tryParse(val) ?? 0,
            ),
            ElevatedButton(
              onPressed: _calculate,
              child: Text("احسب"),
            ),
            SizedBox(height: 20),
            Text("العمر بالسنوات: $ageYears"),
            Text("سن التكليف: $taklifAge"),
            Text("عدد السنوات الكلية: $totalYears"),
            Text("عدد السنوات المصلى: $prayedYears"),
            Text("عدد السنوات المطلوبة: $requiredYears"),
            Text("عدد أيام الطلب: $requiredDays"),
            TextField(
              decoration: InputDecoration(labelText: "عدد السنوات المراد قضاؤها"),
              keyboardType: TextInputType.number,
              onChanged: (val) => planYears = int.tryParse(val) ?? 0,
            ),
            ElevatedButton(
              onPressed: _calculate,
              child: Text("أنشئ خطة"),
            ),
            SizedBox(height: 20),
            Text("الخطة اليومية: $dailyPrayersPlan فروض يوميا بدون الصلاة الواجبه   ً"),
            SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _distributePrayers().entries.map((entry) {
                return Text("${entry.key}: ${entry.value} فروض");
              }).toList(),
            ),
            SizedBox(height: 20),
            Text("الخطة الشهرية:"),
            Wrap(children: _buildMonthlyPlan()),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _reset,
              child: Text("إعادة ضبط البرنامج"),
            ),
          ],
        ),
      ),
    );
  }
}
