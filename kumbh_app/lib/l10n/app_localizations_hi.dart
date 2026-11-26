// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'कुंभ मेला';

  @override
  String get chooseYourLanguage => 'अपनी भाषा चुनें';

  @override
  String get home => 'होम';

  @override
  String get explore => 'एक्सप्लोर';

  @override
  String get map => 'नक्शा';

  @override
  String get more => 'अधिक';

  @override
  String get sos => 'एसओएस';

  @override
  String get planMyVisit => 'मेरी यात्रा की योजना बनाएं';

  @override
  String get emergencyHelpNeeded => 'आपातकालीन सहायता चाहिए?';

  @override
  String get holdToCall => 'कॉल करने के लिए बस बटन दबाए रखें';

  @override
  String get whatsYourEmergency => 'आपकी आपात स्थिति क्या है?';

  @override
  String get policeHelpline => 'पुलिस हेल्पलाइन';

  @override
  String get ambulanceService => 'एम्बुलेंस सेवा';

  @override
  String get lostAndFound => 'खोया और पाया';

  @override
  String get familySafety => 'परिवार की सुरक्षा';

  @override
  String get aiAssistant => 'एआई सहायक';

  @override
  String get reportLost => 'खोया हुआ रिपोर्ट करें';

  @override
  String get reportFound => 'पाया हुआ रिपोर्ट करें';

  @override
  String get helpAndSafety => 'सहायता और सुरक्षा';

  @override
  String get discover => 'खोजें';

  @override
  String get interestingPlaces => 'दिलचस्प जगहें';

  @override
  String get popularLocations => 'लोकप्रिय स्थान';

  @override
  String get viewAll => 'सभी देखें';

  @override
  String get searchLocation => 'स्थान खोजें';

  @override
  String get bestDelicacies => 'सर्वश्रेष्ठ व्यंजन';

  @override
  String get events => 'कार्यक्रम';

  @override
  String get doSAndDonTs => 'क्या करें और क्या न करें';

  @override
  String get keyAnnouncement => 'मुख्य घोषणा';

  @override
  String get faqs => 'अक्सर पूछे जाने वाले प्रश्न';

  @override
  String get studyOnKumbh => 'कुंभ पर अध्ययन';

  @override
  String get placeToExplore => 'खोजने के लिए स्थान';

  @override
  String get spiritualPath => 'आध्यात्मिक पथ';

  @override
  String get todaysEvent => 'आज का कार्यक्रम';

  @override
  String get explorePlacesTitle => 'स्थान खोजें';

  @override
  String get explorePlacesSubtitle => 'मंदिर, घाट, भोजन और सेवाएं खोजें।';

  @override
  String get searchPlacesOrServices => 'स्थान या सेवाएं खोजें';

  @override
  String get clearSearch => 'खोज साफ़ करें';

  @override
  String get filters => 'फ़िल्टर';

  @override
  String get noPlacesMatch => 'आपके फ़िल्टर से कोई स्थान मेल नहीं खाता।';

  @override
  String get tryAdjustingFilters => 'फ़िल्टर बदलकर या हटाकर देखें।';

  @override
  String get foodDataSyncing =>
      'Nashik के भोजन का डेटा सिंक हो रहा है। रिफ्रेश करने के लिए नीचे खींचें।';

  @override
  String get categoryAll => 'सभी';

  @override
  String get categoryGhats => 'घाट';

  @override
  String get categoryTemples => 'मंदिर';

  @override
  String get categoryParking => 'पार्किंग';

  @override
  String get categoryHotels => 'होटल';

  @override
  String get categoryRestaurants => 'रेस्तरां';

  @override
  String get categoryHelpCenters => 'सहायता केंद्र';

  @override
  String get categoryLabel => 'श्रेणी';

  @override
  String get crowdLevelLabel => 'भीड़ का स्तर';

  @override
  String get crowdLabel => 'भीड़';

  @override
  String get crowdLow => 'कम';

  @override
  String get crowdMedium => 'मध्यम';

  @override
  String get crowdHigh => 'अधिक';

  @override
  String get showVerifiedOnly => 'केवल सत्यापित स्थान दिखाएं';

  @override
  String get clearFilters => 'फ़िल्टर साफ़ करें';

  @override
  String get apply => 'लागू करें';

  @override
  String get verified => 'सत्यापित';

  @override
  String get kmAway => 'किमी दूर';

  @override
  String get aboutThisPlace => 'इस स्थान के बारे में';

  @override
  String get noDescriptionAvailable =>
      'इस स्थान के लिए कोई विवरण उपलब्ध नहीं है।';

  @override
  String get location => 'स्थान';

  @override
  String get tapToOpenMaps => 'मैप्स में खोलने के लिए टैप करें';

  @override
  String get getDirections => 'दिशा-निर्देश प्राप्त करें';

  @override
  String get couldNotOpenMaps => 'मैप्स नहीं खुल सका';

  @override
  String get firefighters => 'दमकल सेवा';

  @override
  String get womenHelpline => 'महिला हेल्पलाइन';

  @override
  String get nationalEmergency => 'राष्ट्रीय आपातकाल';

  @override
  String get pressAndHold => '5 सेकंड के लिए दबाए रखें';

  @override
  String holdSeconds(int seconds) {
    return 'दबाए रखें: ${seconds}s...';
  }

  @override
  String callOption(String name) {
    return '$name को कॉल करें?';
  }

  @override
  String get openDialer => 'इससे आपका फ़ोन डायलर खुल जाएगा।';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get call => 'कॉल करें';

  @override
  String get contactUnavailable => 'संपर्क उपलब्ध नहीं है';

  @override
  String get contactUnavailableMsg =>
      'सत्यापित आपातकालीन संपर्क अभी उपलब्ध नहीं है।\nकृपया अपने फ़ोन के आपातकालीन कॉल विकल्प का उपयोग करें।';

  @override
  String get ok => 'ठीक है';

  @override
  String get sosAlreadySubmitted =>
      'SOS अनुरोध हाल ही में भेजा जा चुका है। कृपया अधिकारियों की प्रतिक्रिया की प्रतीक्षा करें।';

  @override
  String get sosTransmitted => 'SOS अनुरोध भेजा गया';

  @override
  String get sosNetworkOffline => 'नेटवर्क ऑफ़लाइन — SMS विकल्प';

  @override
  String get sosTransmittedMsg =>
      'SOS संकट संकेत सर्वर पर भेज दिया गया है। अधिकारियों की पुष्टि की प्रतीक्षा है।';

  @override
  String get sosOfflineMsg =>
      'नेटवर्क उपलब्ध नहीं है। आपके आपातकालीन संपर्कों के लिए SMS खोलने का प्रयास किया जा रहा है।';

  @override
  String get couldNotOpenSms =>
      'SMS ऐप नहीं खुल सका। कृपया सीधे अधिकारियों से संपर्क करें।';

  @override
  String get couldNotOpenDialer =>
      'फ़ोन डायलर नहीं खुल सका। कृपया मैन्युअल रूप से डायल करें।';

  @override
  String get iAmLost => 'मैं खो गया हूँ';

  @override
  String get iAmLostHelp => 'नजदीकी पुलिस चौकी खोजने में मदद पाएं।';

  @override
  String get iNeedDoctor => 'मुझे डॉक्टर की ज़रूरत है';

  @override
  String get iNeedDoctorHelp => 'नजदीकी चिकित्सा शिविर और अस्पताल खोजें।';

  @override
  String get kumbhEvents => 'कुंभ कार्यक्रम';

  @override
  String get couldNotLoadEvents => 'कार्यक्रम लोड नहीं हो सके।';

  @override
  String get retry => 'पुनः प्रयास करें';

  @override
  String get noEventsAvailable =>
      'कोई कार्यक्रम उपलब्ध नहीं है।\nजल्द ही फिर देखें!';

  @override
  String get aboutThisEvent => 'इस कार्यक्रम के बारे में';

  @override
  String get noEventDetails =>
      'इस कार्यक्रम के लिए कोई अतिरिक्त जानकारी उपलब्ध नहीं है।';

  @override
  String get starts => 'प्रारंभ';

  @override
  String get ends => 'समापन';

  @override
  String get kumbhUpdatesNotices => 'कुंभ अपडेट और सूचनाएं';

  @override
  String get triggerSync => 'सिंक करें';

  @override
  String get enableNotifications =>
      'महत्वपूर्ण भीड़ सुरक्षा अलर्ट पाने के लिए सूचनाएं चालू करें।';

  @override
  String get enable => 'चालू करें';

  @override
  String get searchNotices => 'सूचनाएं, यातायात, कार्यक्रम खोजें...';

  @override
  String get noNoticesMatching => 'कोई मेल खाती सूचना नहीं मिली';

  @override
  String get infoUnavailable =>
      'सत्यापित जानकारी अभी उपलब्ध नहीं है।\nकृपया रिफ्रेश करने के लिए नीचे खींचें।';

  @override
  String get categoryOfficial => 'आधिकारिक';

  @override
  String get categoryNews => 'समाचार';

  @override
  String get categorySafety => 'सुरक्षा';

  @override
  String get categoryTraffic => 'यातायात';

  @override
  String get categoryEvents => 'कार्यक्रम';

  @override
  String get categoryEmergency => 'आपातकाल';

  @override
  String get updatedJustNow => 'अभी अपडेट हुआ';

  @override
  String get syncingLatest => 'नवीनतम बदलाव सिंक हो रहे हैं...';

  @override
  String get offlineCached => 'ऑफ़लाइन · सहेजी गई जानकारी दिखाई जा रही है';

  @override
  String get syncFailedRetrying => 'सिंक विफल · स्वतः पुनः प्रयास जारी है';

  @override
  String get officialNotice => 'आधिकारिक सूचना';

  @override
  String get newsAndUpdates => 'समाचार और अपडेट';

  @override
  String get detailsLabel => 'विवरण';

  @override
  String get sourceLabel => 'स्रोत';

  @override
  String get close => 'बंद करें';

  @override
  String get uploadPhoto => 'फ़ोटो अपलोड करें';

  @override
  String get takePhoto => 'फ़ोटो लें';

  @override
  String get openCamera => 'नई फ़ोटो लेने के लिए कैमरा खोलें';

  @override
  String get chooseFromGallery => 'गैलरी से चुनें';

  @override
  String get selectFromGallery => 'गैलरी से मौजूदा फ़ोटो चुनें';

  @override
  String get imageTooLarge => 'फ़ोटो फ़ाइल बहुत बड़ी है। अधिकतम 10MB।';

  @override
  String get permissionRequired =>
      'फ़ोटो तक पहुँचने के लिए अनुमति आवश्यक है। कृपया डिवाइस सेटिंग्स में अनुमति दें।';

  @override
  String get reportLostPerson => 'खोए हुए व्यक्ति की रिपोर्ट करें';

  @override
  String get reportFoundPerson => 'मिले/सुरक्षित व्यक्ति की रिपोर्ट करें';

  @override
  String get fullName => 'पूरा नाम';

  @override
  String get enterFullName => 'पूरा नाम दर्ज करें';

  @override
  String get age => 'आयु';

  @override
  String get gender => 'लिंग';

  @override
  String get genderSelect => 'चुनें';

  @override
  String get genderMale => 'पुरुष';

  @override
  String get genderFemale => 'महिला';

  @override
  String get genderOther => 'अन्य';

  @override
  String get lastSeenLocation => 'अंतिम बार देखे जाने का स्थान';

  @override
  String get contactNumber => 'संपर्क नंबर';

  @override
  String get enterContact => 'संपर्क नंबर दर्ज करें';

  @override
  String get description => 'विवरण';

  @override
  String get enterPersonDetails =>
      'इस व्यक्ति से जुड़ी कोई भी जानकारी दर्ज करें...';

  @override
  String get fillRequiredFields => 'कृपया सभी आवश्यक फ़ील्ड भरें';

  @override
  String get failedToProcessImage => 'फ़ोटो प्रोसेस करने में विफल';

  @override
  String get reportSubmittedCloud =>
      'रिपोर्ट क्लाउड पर सबमिट हो गई! अधिकृत सत्यापन की प्रतीक्षा है।';

  @override
  String get reportSavedDevice =>
      'रिपोर्ट इस डिवाइस पर सहेजी गई — ऑनलाइन होने पर अपलोड होगी।';

  @override
  String get processing => 'प्रोसेस हो रहा है...';

  @override
  String get submitReport => 'रिपोर्ट सबमिट करें';

  @override
  String get mySubmissions => 'मेरे सबमिशन';

  @override
  String get photoSelected => 'फ़ोटो चुनी गई';

  @override
  String get replace => 'बदलें';

  @override
  String get deleteLabel => 'हटाएं';

  @override
  String get processingImage => 'फ़ोटो प्रोसेस हो रही है...';

  @override
  String get reportLostTab => 'खोया रिपोर्ट करें';

  @override
  String get safeFoundTab => 'सुरक्षित/मिले';

  @override
  String get statusApproved => 'स्वीकृत और प्रकाशित';

  @override
  String get statusPendingReview => 'सत्यापन की प्रतीक्षा में';

  @override
  String get statusResolved => 'समाधान हो गया';

  @override
  String get statusWaitingUpload => 'अपलोड की प्रतीक्षा में';

  @override
  String get stayConnectedSafe => 'जुड़े रहें और सुरक्षित रहें';

  @override
  String get lostFoundSubtitle => 'कुछ खोया या पाया है? यहाँ खोजें।';

  @override
  String get authoritySosDesk => 'आधिकारिक SOS कमांड डेस्क';

  @override
  String get policeDispatch => 'पुलिस और चिकित्सा आपात डिस्पैच';

  @override
  String get quickLinks => 'त्वरित लिंक';

  @override
  String get weAreHereToHelp =>
      'हम आपकी मदद के लिए यहाँ हैं,\nआपको किस सहायता की ज़रूरत है?';

  @override
  String get planMyVisitTitle => 'मेरी यात्रा की योजना बनाएं';

  @override
  String get tellUsBasics =>
      'बुनियादी जानकारी दें। बाद में विवरण बदल सकते हैं।';

  @override
  String get stepOneOfTwo => 'चरण 1 / 2';

  @override
  String get whereAreYouFrom => 'आप कहाँ से यात्रा कर रहे हैं?';

  @override
  String get enterCity => 'अपना शहर या गृहनगर दर्ज करें';

  @override
  String get howLongStay => 'आप कितने दिन रुकेंगे?';

  @override
  String get day => 'दिन';

  @override
  String get days => 'दिन';

  @override
  String get minOneDay => 'न्यूनतम: 1 दिन';

  @override
  String get maxThirtyDays => 'अधिकतम: 30 दिन';

  @override
  String get customDays => 'कस्टम दिन (1-30):';

  @override
  String get enterOrigin => 'कृपया दर्ज करें कि आप कहाँ से यात्रा कर रहे हैं';

  @override
  String get whoIsTravelling => 'कौन यात्रा कर रहा है?';

  @override
  String get solo => 'अकेले';

  @override
  String get family => 'परिवार';

  @override
  String get group => 'समूह';

  @override
  String get preferredTransport => 'पसंदीदा परिवहन (वैकल्पिक)';

  @override
  String get train => 'ट्रेन';

  @override
  String get bus => 'बस';

  @override
  String get car => 'कार';

  @override
  String get flight => 'फ्लाइट';

  @override
  String get budgetLabel => 'बजट';

  @override
  String get estimatedBudget => 'आपका अनुमानित बजट क्या है?';

  @override
  String get minBudget => 'न्यूनतम: ₹1,000';

  @override
  String get maxBudget => 'अधिकतम: ₹1,00,000';

  @override
  String get enterCustomAmount => 'कस्टम राशि दर्ज करें:';

  @override
  String get budgetLow => 'कम';

  @override
  String get budgetMedium => 'मध्यम';

  @override
  String get budgetFlexible => 'लचीला';

  @override
  String get personalizeNote =>
      'आपका विवरण आपके लिए एक सुझावित यात्रा कार्यक्रम तैयार करता है।';

  @override
  String get createMyPlan => 'मेरी योजना बनाएं  →';

  @override
  String get suggestedNotBookings => 'सुझाई गई योजनाएं बुकिंग नहीं हैं।';

  @override
  String get welcomeToNashik => 'Nashik में आपका स्वागत है';

  @override
  String get simhasthaGuide => 'सिंहस्थ Nashik गाइड';

  @override
  String get planSimplyTravelSafely => 'सरल योजना। सुरक्षित यात्रा।';

  @override
  String get searchTemplesGhatsHotels => 'मंदिर, घाट, होटल खोजें...';

  @override
  String get getYourPlanReadyToday => 'आज ही अपनी यात्रा योजना तैयार करें।';

  @override
  String get placeToVisit => 'घूमने के स्थान';

  @override
  String get mapsLabel => 'नक्शा';

  @override
  String get liveSyncActive => 'लाइव सिंक सक्रिय · सिस्टम अद्यतन है';

  @override
  String get syncingUpdates => 'नए अपडेट सिंक हो रहे हैं...';

  @override
  String get offlineMode =>
      'ऑफ़लाइन मोड · स्थानीय SQLite रिकॉर्ड दिखाए जा रहे हैं';

  @override
  String get selected => 'चयनित';

  @override
  String get latestOfficialAnnouncements => 'नवीनतम आधिकारिक घोषणाएं';

  @override
  String get noOfficialCirculars =>
      'वर्तमान में कोई आधिकारिक सरकारी परिपत्र सक्रिय नहीं है।';

  @override
  String get cachedNoticesOffline =>
      'ऑफ़लाइन देखने के लिए सहेजी गई आधिकारिक सूचनाएं उपलब्ध हैं';

  @override
  String get readMore => 'और पढ़ें →';

  @override
  String get officialLabel => 'आधिकारिक';

  @override
  String get communityLostAndFound => 'सामुदायिक खोया और पाया';

  @override
  String get lastSeenLabel => 'अंतिम बार देखा गया';

  @override
  String get reportedLabel => 'रिपोर्ट किया गया';

  @override
  String get viewDetails => 'विवरण देखें';

  @override
  String get noActiveCommunityReports => 'कोई सक्रिय सामुदायिक रिपोर्ट नहीं';

  @override
  String get reportLostPersonOrItem =>
      'खोए हुए व्यक्ति या वस्तु की रिपोर्ट करें →';

  @override
  String get privateToYou => 'केवल आपके लिए निजी';

  @override
  String get statusApprovedPublished =>
      'सामुदायिक फ़ीड में स्वीकृत और प्रकाशित';

  @override
  String get statusNotApproved =>
      'सार्वजनिक प्रदर्शन के लिए रिपोर्ट स्वीकृत नहीं हुई';

  @override
  String get statusAwaitingVerification =>
      'आपकी रिपोर्ट सत्यापन की प्रतीक्षा में है';

  @override
  String get statusWaitingQueued =>
      'अपलोड की प्रतीक्षा में — इस डिवाइस पर कतारबद्ध';
}
