import 'package:flutter/material.dart';

class Terms extends StatefulWidget {
  final VoidCallback onAccepted;
  const Terms({super.key, required this.onAccepted});

  @override
  State<Terms> createState() => _TermsState();
}

class _TermsState extends State<Terms> {
  bool isChecked = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Terms of service",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[800],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Privacy Policy",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[800],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                height: 400,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color.fromARGB(135, 122, 119, 119),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(12),
                child: const SingleChildScrollView(
                  child: Column(
                    children: [
                      Text(
                        'ข้อกำหนดและเงื่อนไขใช้บริการ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        ''' 1. แอปพลิเคชัน DiNDiNTalk ให้ใช้บริการกับนักศึกษา อาจารย์ และบุคลากรของมหาวิทยาลัยแม่ฟ้าหลวงเท่านั้น

2. ผู้ใช้งานจะต้องยอมรับข้อกำหนดและเงื่อนไขเหล่านี้ก่อนการเริ่มใช้บริการ

3. ผู้ใช้งานห้ามโพสต์หรือแชร์ข้อความที่มีลักษณะหยาบคาย, ก้าวร้าว, หรือเกินบรรทัดฐานของสังคม การใช้ภาษาที่ไม่เหมาะสม, ข่มขู่, หรือการแสดงออกในรูปแบบที่เป็นการละเมิดความรู้สึกของผู้อื่น

4. ผู้ใช้งานห้ามโพสต์หรือแชร์เนื้อหาที่มีลักษณะลามก อนาจาร หรือรุนแรงซึ่งขัดต่อกฎหมายหรือศีลธรรม

5. ห้ามโพสต์ข้อความที่มีเจตนาใส่ความบุคคลอื่น โดยไม่มีแหล่งที่มาของข้อมูลอ้างอิงที่ชัดเจน หรือการหมิ่นประมาทที่ทำให้บุคคลอื่นได้รับความเสียหาย, ข้อความที่ทำให้เกิดความเกลียดชังหรือความขัดแย้ง

6. ห้ามโพสต์หรือแชร์ข้อความที่มีเจตนาท้าทาย, ชักชวน หรือกระตุ้นให้เกิดการทะเลาะวิวาท หรือการกระทำที่ทำให้เกิดความวุ่นวายในสังคม

7. ห้ามโพสต์หรือแชร์ข้อความที่มีลักษณะเหยียดเพศ เชื้อชาติ ศาสนา หรือสถาบันการศึกษา ไม่ให้เกียรติผู้อื่น

8. ผู้ใช้งานห้ามใช้นามแฝงที่เป็นชื่อจริงของบุคคลอื่นเพื่อหลอกลวงหรือทำให้เกิดความเสียหายต่อบุคคลดังกล่าว

9. ห้ามเผยแพร่ข้อมูลส่วนตัวของผู้อื่น เช่น อีเมล หรือหมายเลขโทรศัพท์ โดยเจตนากลั่นแกล้งหรือทำให้ผู้อื่นได้รับความเดือดร้อน

10. ผู้ใช้งานห้ามโพสต์หรือแชร์ข้อมูลที่เป็นเท็จ หรือข้อมูลที่มีเนื้อหาที่ผิดกฎหมาย

11. DiNDiNTalk จะไม่รับผิดชอบต่อความเสียหายหรือค่าใช้จ่ายที่เกิดจากการใช้บริการแอปพลิเคชัน ไม่ว่าจะเป็นโดยตรงหรือโดยอ้อม 

12. DiNDiNTalk ไม่รับผิดชอบทางกฎหมายต่อข้อมูลที่สร้างโดยผู้ใช้งาน และไม่สามารถรับรองความถูกต้องของข้อมูลที่โพสต์ในแอปพลิเคชัน

13. ผู้ใช้งานต้องรับผิดชอบต่อการกระทำที่ผิดกฎหมายที่เกิดขึ้นจากการใช้งานบริการของ DiNDiNTalk

14. หากมีการแจ้งจากบุคคลที่เกี่ยวข้อง หรือผู้ใช้งานคนอื่นว่าเนื้อหาบนแอปอาจก่อให้เกิดความเสียหาย, DiNDiNTalk ขอสงวนสิทธิ์ในการดำเนินการตามความเหมาะสม เช่น การระงับการเผยแพร่ข้อมูลนั้น ๆ 

15. DiNDiNTalk จะเก็บข้อมูลส่วนตัวของผู้ใช้งาน เช่น ชื่อ, อีเมล เพื่อใช้ในการติดต่อผู้ใช้และส่งข่าวสารที่เกี่ยวข้องกับการใช้บริการ ข้อมูลของผู้ใช้จะถูกเก็บตามนโยบายความเป็นส่วนตัวของ DiNDiNTalk และสามารถใช้ในการโฆษณาจากบุคคลที่สามตามที่เห็นสมควร

16. DiNDiNTalk จะเก็บข้อมูลที่ผู้ใช้งานสร้างขึ้น เช่น ความคิดเห็น, การกดไลค์, หรือข้อมูลในโปรไฟล์ ข้อมูลที่สร้างขึ้นโดยผู้ใช้จะเป็นสิทธิของ DiNDiNTalk และสามารถนำไปใช้ในกิจกรรมการโปรโมตหรือการพัฒนาแอป

17. DiNDiNTalk จะเก็บข้อมูลการใช้งาน เช่น ชนิดของเว็บเบราว์เซอร์, ระบบปฏิบัติการ, หมายเลข IP, และเวลาการใช้งานแอป เพื่อการปรับปรุงการบริการ ข้อมูลนี้จะถูกใช้เพื่อวิเคราะห์พฤติกรรมของผู้ใช้และพัฒนาแอป

18. DiNDiNTalk มีสิทธิ์ในการปรับเปลี่ยนข้อกำหนดและเงื่อนไขการใช้บริการเมื่อใดก็ได้ โดยจะแจ้งให้ทราบผ่านแพลตฟอร์ม''',
                      ),
                      SizedBox(height: 15,),
                      Column(
                        children: [
                          Text(
                            'Terms and Conditions of Service',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '''1. DiNDiNTalk application is available only to students, faculty, and staff of Mae Fah Luang University.

  2. Users must agree to these terms and conditions before using the service.

  3. Users are prohibited from posting or sharing messages that are obscene, offensive, or beyond social norms, using inappropriate language, threatening, or expressing any form of disrespect to others.
  
  4. Users are prohibited from posting or sharing content that is obscene, pornographic, or violent, and that violates the law or morality.
  
  5. Users are prohibited from posting messages intended to defame others without clear source references, or defamatory content that causes damage to others, or messages that incite hatred or conflict.

  6. Users are prohibited from posting or sharing messages intended to challenge, incite, or provoke conflict, or actions that cause public disorder.
  
  7. Users are prohibited from posting or sharing messages that are discriminatory against gender, race, religion, or educational institutions, or that disrespect others.
  
  8. Users are prohibited from using pseudonyms that are not their real names to deceive or harm others.
  
  9. Users are prohibited from disclosing personal information of others, such as email addresses or phone numbers, with the intent to harass or cause distress to others.
  
  10. Users are prohibited from posting or sharing false information. or information containing illegal content.
  
  11. DiNDiNTalk is not responsible for any damages or expenses resulting from the use of the application, whether directly or indirectly.
  
  12. DiNDiNTalk is not legally responsible for information created by users and cannot guarantee the accuracy of information posted on the application.
  
  13. Users are responsible for any illegal actions arising from the use of DiNDiNTalk's services.
  
  14. If any relevant parties or other users are notified that content on the application may cause damage, DiNDiNTalk reserves the right to take appropriate action, such as suspending the dissemination of such information.
  
  15. DiNDiNTalk will collect user personal information, such as name and email address, to contact users and send news related to the use of the service. User information will be collected in accordance with DiNDiNTalk's privacy policy and may be used for advertising by third parties as deemed appropriate.
  
  16. DiNDiNTalk will collect user-generated information, such as comments, likes, or profile information. User-generated information will be owned by DiNDiNTalk and may be used for promotional activities or app development.
  
  17. DiNDiNTalk will collect usage information, such as web browser type, operating system, IP address, and app usage time, to improve the service. This information will be used to analyze user behavior and develop the app.
  
  18. DiNDiNTalk reserves the right to modify the Terms and Conditions of Service at any time, with notice posted on the platform.
  ''',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Checkbox(
                    value: isChecked,
                    onChanged: (bool? value) {
                      setState(() {
                        isChecked = value ?? false;
                      });
                    },
                  ),
                  const Expanded(
                    child: Text(
                      "I agree to all terms and condition.",
                      style: TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isChecked ? widget.onAccepted : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isChecked
                        ? Colors.amber[700]
                        : Colors.grey,
                    disabledBackgroundColor: Colors.grey,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: const StadiumBorder(),
                    foregroundColor: Colors.blueGrey,
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  child: const Text("Next"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
