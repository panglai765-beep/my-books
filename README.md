# စာအုပ်စင် (My Bookshelf — Flutter Android App)

အပြင်မှာဝယ်ထားတဲ့ စာအုပ်စာရင်း၊ ဝယ်ယူသည့်ရက်/ဆိုင်/စျေးနှုန်း၊ ဖတ်ပြီး/ဖတ်နေဆဲ တိုးတက်မှုနှင့် စာအုပ်ထဲမှ နှစ်သက်သောစာသားများကို Offline SQLite ဖြင့် ဖုန်းထဲတွင် သိမ်းဆည်းနိုင်သော Flutter App ဖြစ်ပါသည်။

## GitHub Actions ဖြင့် APK ဖိုင် အလိုအလျောက် ထုတ်ယူနည်း (Android Studio မလိုပါ)

1. GitHub တွင် Repository အသစ်တစ်ခု (ဥပမာ `my_bookshelf_flutter`) ဖန်တီးပါ။
2. ဤ Zip ဖိုင်ကို ဖြည်ပြီး အထဲရှိ ဖိုင်အားလုံး (`.github/workflows/build_apk.yml` အပါအဝင်) ကို GitHub Repository ထဲသို့ Push (သို့မဟုတ် Upload) လုပ်ပါ။
3. GitHub Repository ၏ **Actions** Tab သို့ ဝင်ပြီး **Build Android APK** Workflow အစိမ်းရောင် အမှန်ခြစ်ပြပြီးသည်အထိ ၃–၅ မိနစ်ခန့် စောင့်ပါ။
4. ပြီးသွားလျှင် အောက်ဆုံးရှိ **Artifacts** နေရာမှ `my-bookshelf-android-apk` ကို Download ဆွဲပြီး Android ဖုန်းထဲ Install လုပ်၍ တန်းသုံးနိုင်ပါပြီ။
