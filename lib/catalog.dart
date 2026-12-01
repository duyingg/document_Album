part 'catalog_documents.dart';
part 'catalog_public_services.dart';
part 'catalog_qualifications.dart';

typedef CertificateSample = ({String asset, String caption});

class Certificate {
  const Certificate({
    required this.id,
    required this.name,
    required this.category,
    required this.purpose,
    required this.proof,
    required this.conditions,
    required this.steps,
    this.custom = false,
  });

  final String id;
  final String name;
  final String category;
  final String purpose;
  final String proof;
  final List<String> conditions;
  final List<String> steps;
  final bool custom;

  bool get isDocument =>
      const {'基础证件', '出行证件', '家庭与财产', '经营证照', '公共服务'}.contains(category);

  String get searchAliases => switch (id) {
    'resident_id' => '身份证 二代身份证',
    'hk_mt_residence_permit' => '港澳居民居住证 台湾居民居住证 台胞居住证 港澳台居住证',
    'household_register' => '户口本 户口册',
    'temporary_id' => '临时身份证',
    'bank_card' => '储蓄卡',
    'social_security_card' => '社保卡',
    'digital_social_security_card' => '电子社保卡 电子社保',
    'medical_insurance_code' => '医保电子凭证 医保卡',
    'driver_license' => '驾照 驾驶执照 C1 C2',
    'digital_driver_license' => '电子驾驶证 电子驾照 交管12123',
    'vehicle_license' => '行驶本',
    'digital_vehicle_license' => '电子行驶证 电子行驶本 交管12123',
    'vehicle_registration' => '汽车绿本 车辆登记证',
    'hk_macao_permit' => '港澳证 双程证',
    'taiwan_permit' => '大通证',
    'birth_certificate' => '出生证',
    'property_certificate' => '房产证 房本',
    'college_diploma' => '毕业证 学历证',
    'chsi_graduation_verification' => '学信网学历备案表 学历验证报告 学历证明 学信网',
    'chsi_student_status_verification' => '学籍报告 学信网学籍 在读学籍证明',
    'chsi_degree_verification' => '学位验证报告 学信网学位报告 学位在线报告',
    'chsi_higher_education_authentication' => '学历认证报告 国内学历认证 早期学历认证',
    'business_license' => '企业执照 个体工商户执照 工商营业执照 电子营业执照',
    'food_business_permit' => '食许证 食品经营许可 餐饮许可证 餐饮服务许可',
    'overseas_degree_authentication' => '留服认证 中留服 海外学历认证 境外学历认证',
    'veteran_preferential_card' => '退役军人优待卡 退伍军人优待证',
    'digital_blood_donation_certificate' => '献血证 电子献血证 全国无偿献血证',
    'bachelor_degree' => '学位证 学士证',
    'teacher_certificate' => '教师资格证 教资',
    'ntce' => '教资考试 NTCE',
    'constructor_1' => '一建',
    'constructor_registration' => '一级注册建造师 一建注册 一建注册证',
    'pharmacist_registration' => '执业药师注册 执业药师电子注册证 药师注册证',
    'accounting_junior' => '初级会计 初会',
    'accounting_intermediate' => '中级会计 中会',
    'cpa' => 'CPA 注会',
    'legal' => '法考 司法考试',
    'ncre' => 'NCRE 计算机一级 计算机二级 计算机三级 计算机四级',
    'putonghua' => '普通话证 普通话等级证',
    'pets' => '公共英语 公共英语等级考试',
    'cet4' => 'CET4 英语四级 四级成绩单',
    'cet6' => 'CET6 英语六级 六级成绩单',
    'social_worker' => '社工证 社工考试',
    'low_voltage_electrician' => '低压电工证 电工操作证',
    'fusion_welding' => '焊工证 焊接操作证',
    'red_cross_first_aider' => '急救证 救护员证',
    'infant_caregiver' => '育婴师',
    'childcare_worker' => '保育员',
    _ => '',
  };

  CertificateSample? get sample =>
      _samples[id] ??
      switch (id) {
        'pharmacist' => (
          asset: 'assets/samples/professional_admission_cover.jpg',
          caption: '准入类专业技术人员职业资格证书通用封面',
        ),
        'accounting_junior' ||
        'accounting_intermediate' ||
        'software_qualification' => (
          asset: 'assets/samples/professional_proficiency_cover.jpg',
          caption: '水平评价类专业技术人员职业资格证书通用封面',
        ),
        'internet_marketing' || 'infant_caregiver' => (
          asset: 'assets/samples/occupational_skill_template.jpg',
          caption: '职业技能等级证书通用空白参考样式',
        ),
        'low_voltage_electrician' || 'fusion_welding' => (
          asset: 'assets/samples/special_operation_template.jpg',
          caption: '2026 年版特种作业操作证通用空白样式',
        ),
        _ => null,
      };

  List<CertificateSample> get samples => [?sample, ...?_extraSamples[id]];

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'purpose': purpose,
    'proof': proof,
    'conditions': conditions,
    'steps': steps,
    'custom': custom,
  };

  factory Certificate.fromJson(Map<String, dynamic> j) => Certificate(
    id: j['id'] as String,
    name: j['name'] as String,
    category: j['category'] as String? ?? '自定义',
    purpose: j['purpose'] as String? ?? j['summary'] as String? ?? '',
    proof: j['proof'] as String? ?? '',
    conditions: List<String>.from(j['conditions'] as List? ?? []),
    steps: List<String>.from(j['steps'] as List? ?? []),
    custom: j['custom'] as bool? ?? true,
  );
}

final _fullwidthAscii = RegExp(r'[\uFF01-\uFF5E]');
final _searchSeparators = RegExp(r'[\s\u3000,.;:/、。·()\[\]【】《》_-]+');

String _normalizeSearchText(String text) => text
    .replaceAllMapped(
      _fullwidthAscii,
      (match) => String.fromCharCode(match[0]!.codeUnitAt(0) - 0xFEE0),
    )
    .toLowerCase()
    .replaceAll(_searchSeparators, ' ')
    .trim();

List<Certificate> searchCertificates(
  Iterable<Certificate> candidates,
  String query,
) {
  final normalized = _normalizeSearchText(query);
  if (normalized.isEmpty) return candidates.toList();

  final terms = normalized.split(' ');
  final compactQuery = terms.join();
  final exact = <Certificate>[];
  final names = <Certificate>[];
  final details = <Certificate>[];

  for (final item in candidates) {
    final title = _normalizeSearchText(item.name);
    final aliases = _normalizeSearchText(item.searchAliases);
    if (title.replaceAll(' ', '') == compactQuery ||
        aliases.split(' ').contains(compactQuery)) {
      exact.add(item);
      continue;
    }

    final nameText = '$title $aliases';
    if (terms.every(nameText.contains)) {
      names.add(item);
      continue;
    }

    final detailText = _normalizeSearchText(
      '${item.category} ${item.purpose} ${item.proof}',
    );
    if (terms.every(
      (term) => nameText.contains(term) || detailText.contains(term),
    )) {
      details.add(item);
    }
  }
  return [...exact, ...names, ...details];
}

const _samples = <String, CertificateSample>{
  'chsi_student_status_verification': (
    asset: 'assets/samples/chsi_student_status_verification.jpg',
    caption: '公开办事材料中的教育部学籍在线验证报告样本，已遮盖个人信息及校验码',
  ),
  'chsi_degree_verification': (
    asset: 'assets/samples/chsi_degree_verification.jpg',
    caption: '公开办事材料中的中国高等教育学位在线验证报告样本，已遮盖个人信息及校验码',
  ),
  'chsi_higher_education_authentication': (
    asset: 'assets/samples/chsi_higher_education_authentication.jpg',
    caption: '深圳市公开附件中的中国高等教育学历认证报告样本',
  ),
  'constructor_1': (
    asset: 'assets/samples/constructor_1.jpg',
    caption: '公开资料中的一级建造师职业资格证书内页，示例专业为市政公用工程',
  ),
  'elderly_caregiver': (
    asset: 'assets/samples/elderly_caregiver.jpg',
    caption: '养老护理员三级／高级工职业技能等级证书示例，身份和核验信息已遮盖',
  ),
  'food_business_permit': (
    asset: 'assets/samples/food_business_permit.jpg',
    caption: '北京政务服务网发布的食品经营许可证副本样本，二维码已遮盖',
  ),
  'overseas_degree_authentication': (
    asset: 'assets/samples/overseas_degree_authentication.jpg',
    caption: '教育部留学服务中心发布的国外学历学位认证书样本',
  ),
  'constructor_registration': (
    asset: 'assets/samples/constructor_registration.jpg',
    caption: '住房城乡建设部发布的一级建造师电子注册证书式样',
  ),
  'pharmacist_registration': (
    asset: 'assets/samples/pharmacist_registration.jpg',
    caption: '北京政务服务网发布的执业药师注册证样本，身份和二维码信息已遮盖',
  ),
  'credit_card': (
    asset: 'assets/samples/credit_card.jpg',
    caption: '中国银行公开的长城环球通信用卡卡面示例，卡号和姓名已遮盖',
  ),
  'social_worker': (
    asset: 'assets/samples/social_worker.jpg',
    caption: '助理社会工作师职业资格证书公开扫描件，身份和核验信息已遮盖',
  ),
  'childcare_worker': (
    asset: 'assets/samples/childcare_worker.jpg',
    caption: '广东科技学院职业技能鉴定所公开的保育师证书样本，身份和核验信息已遮盖',
  ),
  'hk_mt_residence_permit': (
    asset: 'assets/samples/hk_mt_residence_permit.jpg',
    caption: '港澳居民和台湾居民居住证国徽面式样，截取自深圳市公开附件',
  ),
  'digital_social_security_card': (
    asset: 'assets/samples/digital_social_security_card.jpg',
    caption: '人社部门公开的电子社保卡卡面示例',
  ),
  'digital_driver_license': (
    asset: 'assets/samples/digital_driver_front.jpg',
    caption: '公安部交管局发布的电子驾驶证正页示例，身份字段和校验码已遮盖',
  ),
  'digital_vehicle_license': (
    asset: 'assets/samples/digital_vehicle_license.jpg',
    caption: '政务指南公布的电子行驶证照面示例',
  ),
  'business_license': (
    asset: 'assets/samples/business_license.jpg',
    caption: '市场监管部门发布的纸质营业执照样式',
  ),
  'veteran_preferential_card': (
    asset: 'assets/samples/veteran_preferential_card.jpg',
    caption: '威海市退役军人事务局公布的退役军人优待证正面样式',
  ),
  'digital_blood_donation_certificate': (
    asset: 'assets/samples/digital_blood_donation_certificate.jpg',
    caption: '上海市血液管理办公室公开的随申办照面示例，身份信息和二维码已遮盖',
  ),
  'chsi_graduation_verification': (
    asset: 'assets/samples/chsi_graduation_verification.jpg',
    caption: '上海中医药大学公开的学信网学历备案表示例节选，身份与核验信息已遮盖',
  ),
  'resident_id': (
    asset: 'assets/samples/resident_id.png',
    caption: '居民身份证人像面公开样张',
  ),
  'bank_card': (asset: 'assets/samples/bank_card.png', caption: '通用银行卡正面示意'),
  'passport': (asset: 'assets/samples/passport.png', caption: '中国普通电子护照封面'),
  'cet4': (asset: 'assets/samples/cet4.png', caption: '2016 年版纸质成绩报告单样张'),
  'cet6': (asset: 'assets/samples/cet6.png', caption: '2016 年版纸质成绩报告单样张'),
  'social_security_card': (
    asset: 'assets/samples/social_security_card.jpg',
    caption: '广州市人社局公布的第三代社会保障卡卡面',
  ),
  'hk_macao_permit': (
    asset: 'assets/samples/hk_macao_permit.jpg',
    caption: '国家移民管理局发布的往来港澳通行证样张',
  ),
  'taiwan_permit': (
    asset: 'assets/samples/taiwan_permit.jpg',
    caption: '国家移民管理局发布的往来台湾通行证样张',
  ),
  'birth_certificate': (
    asset: 'assets/samples/birth_certificate.jpg',
    caption: '国家卫健委发布的第七版出生医学证明正页样证',
  ),
  'property_certificate': (
    asset: 'assets/samples/property_certificate.jpg',
    caption: '中国雄安官网发布的不动产权证书封面',
  ),
  'marriage_certificate': (
    asset: 'assets/samples/marriage_certificate.jpg',
    caption: '结婚证封面，Neat 摄影，CC BY-SA 3.0，已裁切',
  ),
  'driver_license': (
    asset: 'assets/samples/driver_license.jpg',
    caption: '驾驶证封套，Kcx36 摄影，CC BY-SA 4.0，已裁切',
  ),
  'household_register': (
    asset: 'assets/samples/household_register.jpg',
    caption: '居民户口簿封面',
  ),
  'temporary_id': (
    asset: 'assets/samples/temporary_id.jpg',
    caption: '临时居民身份证名称面，Kcx36 扫描，CC BY-SA 4.0，已裁切',
  ),
  'residence_permit': (
    asset: 'assets/samples/residence_permit.jpg',
    caption: '北京市居住证卡面示例',
  ),
  'medical_insurance_code': (
    asset: 'assets/samples/medical_insurance_code.jpg',
    caption: '国家医保局发布的医保码入口示例',
  ),
  'vehicle_license': (
    asset: 'assets/samples/vehicle_license.jpg',
    caption: '机动车行驶证纸质正页字段示意',
  ),
  'vehicle_registration': (
    asset: 'assets/samples/vehicle_registration.jpg',
    caption: '机动车登记证书封面示意',
  ),
  'college_diploma': (
    asset: 'assets/samples/college_diploma.jpg',
    caption: '长春大学公布的本科毕业证书封面式样',
  ),
  'bachelor_degree': (
    asset: 'assets/samples/bachelor_degree.jpg',
    caption: '成都信息工程大学发布的学士学位证书样本',
  ),
  'teacher_certificate': (
    asset: 'assets/samples/teacher_certificate.jpg',
    caption: '教师资格证书纸质封面示例',
  ),
  'nurse_registration': (
    asset: 'assets/samples/nurse_registration.jpg',
    caption: '北京市政务服务平台公布的护士执业证书封面',
  ),
  'tour_guide': (
    asset: 'assets/samples/tour_guide.jpg',
    caption: '导游资格证书纸质封面示例',
  ),
  'red_cross_first_aider': (
    asset: 'assets/samples/red_cross_first_aider.jpg',
    caption: '浦江县发布的红十字救护员证书式样',
  ),
  'ntce': (asset: 'assets/samples/ntce.jpg', caption: '中小学教师资格考试合格证明，截取标题局部'),
  'cpa': (asset: 'assets/samples/cpa.jpg', caption: '中注协 2019 年公布的全科合格信息确认单式样'),
  'legal': (
    asset: 'assets/samples/legal.jpg',
    caption: '北京市司法局公布的法律职业资格证书封面照片',
  ),
  'ncre': (asset: 'assets/samples/ncre.jpg', caption: '全国计算机等级考试二级纸质合格证书示例'),
  'putonghua': (
    asset: 'assets/samples/putonghua.jpg',
    caption: '武汉学院展示的普通话水平测试等级证书封面',
  ),
  'pets': (asset: 'assets/samples/pets.jpg', caption: '全国英语等级考试纸质合格证书封面示例'),
};

const _extraSamples = <String, List<CertificateSample>>{
  'digital_blood_donation_certificate': [
    (
      asset: 'assets/samples/digital_blood_donation_entry.jpg',
      caption: '咸阳市中心血站公布的全国电子无偿献血证查看入口',
    ),
  ],
  'resident_id': [
    (
      asset: 'assets/samples/resident_id_emblem.jpg',
      caption: '居民身份证国徽面，CC0 公开照片，签发机关及日期已遮盖',
    ),
  ],
  'digital_driver_license': [
    (
      asset: 'assets/samples/digital_driver_back.jpg',
      caption: '公安部交管局发布的电子驾驶证副页示例，住址已遮盖',
    ),
  ],
};

const builtInCertificates = <Certificate>[
  Certificate(
    id: 'resident_id',
    name: '居民身份证',
    category: '基础证件',
    purpose: '用于需要按实名核验办理人的业务，例如住宿登记、银行开户、乘车和政务窗口办事。需要核验签发机关和有效期时，一并出示国徽面。',
    proof: '公安机关签发的居民法定身份证件。人像面用于核对姓名、照片、公民身份号码和证载住址，国徽面记载签发机关和有效期限。证明当前户籍或实际居住情况时，按事项另备户口簿或居住材料。',
    conditions: [
      '首次申领｜居住在境内的中国公民年满 16 周岁应申领，通常需交验居民户口簿。未满 16 周岁的可以申领，由监护人陪同办理，按受理地要求提供监护人身份证明和监护关系证明。',
      '异地办理｜跨省首次申领所需材料以受理地要求为准。例如非京籍在北京申领，受理点会按年龄及在京工作、学习或居住情况核验材料。',
      '换领或补领｜证件到期、姓名改变或严重损坏时申请换领，遗失时申请补领。换领通常需交验并按要求交回原证。',
      '有效期｜未满 16 周岁申领的证件有效期为 5 年，16 至 25 周岁为 10 年，26 至 45 周岁为 20 年，46 周岁以上为长期有效。',
    ],
    steps: [
      '确认受理窗口｜向公安户籍窗口确认受理范围及是否需要预约。带居民户口簿、本人的现有证件或辅助证明，未成年人同时备好监护人材料。',
      '到场核验｜填写居民身份证申领登记表，按现场要求采集人像和指纹，核对登记信息。',
      '领取证件｜确认受理回执上的预计出证日期及领取方式。按窗口安排现场领证或邮寄领证。',
      '急用或领证有误｜办理正式证期间急需用证，可向受理公安机关询问临时居民身份证。领到新证后核对姓名、号码、照片和有效期，发现登记有误及时联系受理点。',
    ],
  ),
  Certificate(
    id: 'bank_card',
    name: '银行卡（借记卡）',
    category: '基础证件',
    purpose: '关联本人银行账户，可办理存取现金、转账、消费及其他开通的服务。具体限额由开户类别和银行规则决定。',
    proof: '实体卡是使用所关联银行账户的介质。需要证明账户归属或交易情况时，可向银行申请相应账户证明或流水。',
    conditions: [
      '实名办理｜申请普通借记卡通常需提供符合实名制要求的有效身份证件，配合银行核验身份和用途。部分银行要求预留本人实名手机号。',
      '未成年人及特殊卡种｜由拟开户银行确认能否办理、是否由监护人陪同或代办，以及需要的身份证明、监护材料和补充资料。',
    ],
    steps: [
      '选银行和卡种｜确认是普通借记卡，向拟开户银行了解受理网点、身份证明及是否有其他材料要求。',
      '提交开户申请｜本人携带证件到受理网点办理，填写实名信息、手机号和账户用途。支持在线申请的卡种，可先申请再按通知到指定网点领卡。',
      '领卡与启用｜核对卡片和账户信息，按银行要求设置交易密码及启用卡片。由单位批量代办的卡片通常还需本人持证件到网点或指定渠道启用。',
    ],
  ),
  Certificate(
    id: 'passport',
    name: '中国普通护照',
    category: '基础证件',
    purpose: '用于因私出国旅行、探亲、留学或工作，以及赴外办理签证、办理登机或在境外核验身份。买票前可核对目的地和中转地要求的护照剩余有效期、签证及停留期限。',
    proof: '普通护照证明中国公民出入国境及在境外的国籍和身份。资料页载明中英文姓名、护照号码、出生日期和有效期。目的地是否准许入境，由该地的签证或免签政策决定。',
    conditions: [
      '本人申领｜在中国境内因私申领时，本人向公安出入境接待窗口申请。通常需申请表、符合要求的近期免冠照片和有效居民身份证。',
      '未满 16 周岁｜通常由监护人陪同，提交监护关系证明和监护人的有效身份证明。委托陪同的，按要求另备委托书及陪同人的身份证明。',
      '特殊情形｜登记备案的国家工作人员需按管理权限提交单位审批意见。换发通常交验原护照，遗失、损毁补发按窗口要求提交情况说明。',
      '换发原因｜护照签证页即将用完、有效期不足 6 个月，或目的地要求更长的剩余有效期时，可按对应情形准备原护照及受理机关要求的材料。',
    ],
    steps: [
      '选择窗口｜查看当地公安出入境接待窗口的受理时间，按需要预约，准备申请材料。',
      '提交与采集｜到窗口提交材料并接受核验。按办理要求采集签名、照片与指纹信息，核对申请表及受理回执。',
      '缴费和领取｜通过受理窗口指定渠道缴费，按回执查询进度，选择现场领取或邮寄。户籍地申请通常 7 个工作日内签发，跨省申请时限按异地办证规定执行。',
      '核对资料页｜领证后比对姓名拼音、出生日期、号码和有效期。已用旧护照办理签证或预订行程时，向相关机构确认换证后的使用办法。',
    ],
  ),
  ..._additionalDocuments,
  ..._publicServiceDocuments,
  Certificate(
    id: 'ntce',
    name: '中小学教师资格考试',
    category: '职业资格',
    purpose: '笔试和面试通过后，可凭合格证明申请认定对应学段和学科的教师资格。完成认定后，可在教师招聘或任教资格审核中提交教师资格证。',
    proof: '考试合格证明说明你通过了对应学段和学科的笔试和面试，有效期为 3 年。教师资格证由认定机构另行颁发。',
    conditions: [
      '基本条件｜具备中国国籍，或属于在内地学习、工作、生活且符合报考政策的港澳台居民。遵守法律、具备良好品行，并符合教师资格体检标准。',
      '学历门槛｜以北京 2026 年下半年面试为例，幼儿园、小学的师范类最低分别为幼儿师范、中等师范毕业，非师范类均须大专以上。初中须大专以上，高中和中职文化课、专业课须本科以上。中职实习指导还须中职以上学历及相应专业技术职务或工人技术等级。其他省份按当地当期门槛执行。',
      '报考地和在校生｜选择接受本人户籍、居住证或学籍的考区。普通高校在校生按考区规定的年级提供学籍证明，大专生可报年级与本科生可能不同。',
      '参加面试｜对应类别的笔试各科成绩均合格且在有效期内。单科笔试成绩通常保留 2 年。',
      '教师资格认定｜考试合格证明须在有效期内。同时具备认定学段所需学历、体检和普通话水平。普通话一般要求二级乙等或以上，部分学科在当地要求更高。',
    ],
    steps: [
      '报笔试｜在中小学教师资格考试报名系统选省份、考区、学段和科目，填写身份与学历信息并上传照片。审核通过后在规定时间内缴费。',
      '参加笔试｜报名系统下载准考证，带准考证和有效身份证件到考点。成绩公布后确认对应学段各科均已通过。',
      '报考面试｜笔试合格且成绩有效时，在面试报名期选择学科与考区，完成审核和缴费。参加结构化问答、试讲或演示及答辩。',
      '下载考试合格证明｜笔试、面试均合格后，在考试系统的合格证明查询中下载证明。',
      '认定并领证｜在中国教师资格网报认定，选择属地认定机构，按要求核验学历与普通话证书、参加体检并提交材料。认定通过后按当地安排领取教师资格证。',
    ],
  ),
  Certificate(
    id: 'cpa',
    name: '注册会计师全国统一考试',
    category: '职业资格',
    purpose: '全科合格可作为申请注册会计师注册的考试材料，也可在会计、审计等岗位求职时提交。申请执业注册还需要审计业务经历。',
    proof: '专业阶段合格证证明六科考试已通过。全科合格证还证明通过了综合阶段的职业能力综合测试。',
    conditions: [
      '专业阶段｜以 2026 年内地报名口径为例，申请人须为具备完全民事行为能力的中国公民，并具备大专及以上毕业学历，或会计及相关专业的中级或以上技术职称。',
      '综合阶段｜具备完全民事行为能力，并已经取得专业阶段考试合格证。',
      '限制报名｜注册会计师证书被吊销未满 5 年、考试禁考期限未满或已取得全科合格证等情形不能重复报考。欧洲考区和其他考生类别按对应简章报名。',
      '执业注册｜以考试合格申请注册时，还须在中国境内从事审计业务 2 年以上，并通过省级注册会计师协会审核。',
    ],
    steps: [
      '网上报名｜在全国统一考试网报系统注册，上传照片，选考区和阶段。专业阶段可从会计、审计、财管、经济法、税法、战略六科中选择当年要考的科目。',
      '核验资格并交费｜首次报名时按系统提示核验学历或提交职称等材料。应届毕业生按当年安排补充学历核验。交费后查看报名状态，再下载准考证。',
      '通过专业阶段｜专业阶段单科过线成绩保留 5 年，在连续 5 个考试年度内通过全部六科后，在网报系统下载专业阶段电子合格证。',
      '通过综合阶段｜报名参加职业能力综合测试的两卷考试，成绩合格后按当年通知下载全科电子合格证。',
      '申请执业注册｜如需执业，满足审计年限后向省级注册会计师协会提交注册申请和经历材料。',
    ],
  ),
  Certificate(
    id: 'legal',
    name: '国家统一法律职业资格考试',
    category: '职业资格',
    purpose: '可用于申请律师、公证员等执业资格，或作为初任法官、检察官等岗位的资格材料。各职位仍有任职、培训或实习要求。',
    proof: '法律职业资格证书证明考试成绩达到适用标准，且经申请与审核后被授予法律职业资格。律师执业证与任职手续另行办理。',
    conditions: [
      '基本条件｜具有中国国籍、完全民事行为能力，具备良好品行，符合宪法和选举权等报名要求。因故意犯罪受刑事处罚或处于禁考期等情形不得报名。',
      '学历专业三择一｜全日制普通高校法学类本科并取得学士或以上学位。或全日制非法学类本科或以上并取得法律硕士、法学硕士及以上学位。或全日制非法学类本科或以上、取得相应学位且从事法律工作满 3 年。',
      '过渡和放宽｜2018 年 4 月 28 日前已取得学籍、考籍或相应学历者可适用过渡办法。2026 至 2030 年，列入放宽地区的户籍申请人可按当年政策放宽到高等学校本科毕业。',
      '资格授予｜主观题达到适用合格线，且申请时能提交符合报名路径的学历、学位及必要的户籍或法律工作经历材料。',
    ],
    steps: [
      '报名客观题｜登录司法部法考报名系统，填报身份、学历学位及考区信息，上传照片，在规定时间交费。用法律工作年限报名时提交相应证明和承诺。',
      '参加客观题｜下载准考证后参加两卷考试。公布成绩后确认是否达到适用合格线。',
      '报名并参加主观题｜当年客观题合格或上年合格成绩仍有效，可按公告报名主观题、交费、打印准考证并参加考试。',
      '申请授予资格｜主观题合格后在指定期间登录司法部平台填报申请，按受理地要求交验身份证、学历学位及适用的户籍或工作证明。审核授予后按通知领证。',
    ],
  ),
  Certificate(
    id: 'ncre',
    name: '全国计算机等级考试',
    category: '技能考试',
    purpose: '可作为办公软件、程序设计、数据库或网络等计算机应用能力的凭证，用于院校或用人单位认可的场景。',
    proof: '证书证明通过指定级别和科目。例如二级 MS Office 对应办公应用，二级 Python 对应该语言的程序设计能力。',
    conditions: [
      '报名资格｜面向社会报名，一般不限制年龄、职业、学历或在校身份。须使用符合考点要求的有效身份证件。',
      '一级至三级｜报名时可直接选相应科目。通常总成绩 60 分及以上为及格。二级语言类和数据库类还要求选择题拿到该部分满分的至少 50%。',
      '四级｜通过对应四级科目，并已取得或同时取得配套的三级证书。例如四级网络工程师须有三级网络技术证书。',
    ],
    steps: [
      '选级别和科目｜先确定用途，例如办公选一级或二级 Office，编程可选二级 Python。查看省级承办机构本期开考科目和考点。',
      '报名并缴费｜在全国计算机等级考试报名系统选择省份和考点，填报证件信息、上传照片，确认级别和科目后完成缴费。',
      '参加机考｜按省级安排打印准考证，携带准考证和有效身份证件到指定机房参加考试。',
      '查询成绩和证书｜成绩公布后通过中国教育考试网查询。符合取证条件时可下载电子证书。',
    ],
  ),
  Certificate(
    id: 'putonghua',
    name: '普通话水平测试',
    category: '技能考试',
    purpose: '可在教师资格认定、播音主持和其他有普通话要求的岗位中提交。所需等级取决于学科或岗位。',
    proof: '等级证书证明普通话测试达到标注的等级。分三级，每级分甲、乙两等。纸质和电子证书具有同等效力。',
    conditions: [
      '报名资格｜社会人员可自愿在就近、方便的测试站报名。在境内学习、工作或生活满 3 个月的港澳台及外籍人员也可自愿申请。',
      '取证分数｜总分 100 分，一级甲、一级乙、二级甲、二级乙、三级甲、三级乙的起点依次为 97、92、87、80、70、60 分。到达哪个起点，就对应哪个等级区间。',
      '岗位等级｜以岗位要求为目标。比如一般教师资格认定需要二级乙等或以上，部分地区的语文学科要求二级甲等或以上。',
    ],
    steps: [
      '选测试站｜通过国家普通话水平测试在线报名系统或当地测试站报名入口选批次，确认该批次面向社会考生还是本校学生。',
      '提交资料｜填身份证件信息，按站点要求上传照片、缴费，查看报名结果和准考证上的测试时间。',
      '完成测试｜带有效身份证件和准考证到测试站，按指引完成单音节字词、多音节词语、短文朗读和命题说话等项目。',
      '查分取证｜通过成绩查询服务核对等级。成绩发布后按当地安排领取纸质证书，或通过国家政务服务平台查看电子证照。',
    ],
  ),
  Certificate(
    id: 'pets',
    name: '全国英语等级考试（PETS）',
    category: '教育考试',
    purpose: '可作为英语能力证明提交给接受 PETS 的单位。是否满足求职、学业或课程免考条件，要看接收机构的规则。',
    proof: '合格证书证明同一等级的笔试和口试都达到标准。它记录的是 PETS 级别，与大学英语四六级成绩分开计算。',
    conditions: [
      '报名对象｜通常不限制职业、户籍或学历，仍在接受九年义务教育的学生暂不在开放范围内。',
      '选择级别｜PETS 设一级至五级。各批次、考区实际开放的级别不同，报名时可直接选择本人英语程度适合的开考级别。',
      '取证分数｜同级笔试不少于 60 分、口试不少于 3 分，须在同一次或相邻两次考试中均达到该标准。',
    ],
    steps: [
      '网上报名｜在 PETS 报名系统选考区及级别，填写身份信息、上传近期免冠证件照，选择笔试、口试或两项一起报名，并在截止前缴费。',
      '参加考试｜下载各科准考证，携带报名使用的有效身份证件按各科安排应考。若已有相邻一次同级的单科合格成绩，可报另一科。',
      '查询并下载｜在中国教育考试网查成绩，达到同级双科合格条件后下载对应级别电子合格证书。',
    ],
  ),
  Certificate(
    id: 'cet4',
    name: '大学英语四级成绩报告单',
    category: '教育考试',
    purpose: '可在要求提供英语成绩的升学、求职等场景提交。四级笔试达到 425 分，是报考英语六级的成绩条件之一。',
    proof: '成绩报告单显示当次四级笔试总分及各部分成绩，口试结果按实际参加情况记录。425 分用于六级报考门槛。',
    conditions: [
      '报考对象｜按学校审核的学籍名单报名，主要面向符合条件的在校本科生、专科生和研究生。报考四级笔试前须修完大学英语四级课程。',
      '学校限制｜由学校审核报名校区、在读状态及可报科目。报名页面显示没有报考资格时，先联系本校教务部门核对学籍数据。',
      '口试条件｜如需报四级口试，先完成当次四级笔试报名与缴费，再根据开放考位单独报名口试。',
    ],
    steps: [
      '确认学籍与资格｜在学校报名时段登录 CET 报名系统，查询姓名、学籍及可报科目。发现信息错误先找学校核改。',
      '选择科目并缴费｜选择英语四级笔试并缴费。如报口试，继续选择口试考点、时段并缴费。',
      '参加考试｜按学校安排下载或领取准考证，携带指定证件参加笔试或口试。',
      '下载成绩报告单｜成绩发布后在中国教育考试网查询并下载电子报告单。2026 年上半年起统一提供电子成绩报告单。',
    ],
  ),
  Certificate(
    id: 'cet6',
    name: '大学英语六级成绩报告单',
    category: '教育考试',
    purpose: '可在研究生招生、岗位报名等要求提交大学英语六级成绩的场景使用。具体成绩门槛由接收单位设置。',
    proof: '成绩报告单显示英语六级笔试总分和各部分成绩，口试结果按实际参加情况记录。',
    conditions: [
      '在校资格｜学籍由所在学校审核。报考六级笔试前，须修完大学英语六级课程，且大学英语四级笔试达到 425 分。',
      '资格复核｜系统未匹配四级成绩时，可按报名页面提示提交往次四级笔试准考证号做资格复核，学籍信息错误由学校处理。',
      '口试条件｜先完成当次六级笔试报名及缴费，再报名六级口试。',
    ],
    steps: [
      '确认可报科目｜在学校报名时段登录 CET 报名系统，核对学籍，并确认四级成绩与六级报考资格。',
      '选择科目并缴费｜选择英语六级笔试并支付考试费，需要口试时再选择口试考位及缴费。',
      '按准考证应考｜按规定下载或领取笔试及口试准考证，带指定证件参加相应考试。',
      '下载成绩报告单｜在中国教育考试网的成绩查询服务中下载电子报告单，提交时可用报告单编号查验。',
    ],
  ),
  Certificate(
    id: 'social_worker',
    name: '社会工作者职业资格考试',
    category: '职业资格',
    purpose: '证书可用于社会工作服务机构、社区及相关岗位的招聘、职级评聘。报考高级社会工作师时，中级资格可作为前置材料。',
    proof: '初级、中级证书说明通过对应级别的社会工作专业考试。高级考试合格先取得成绩合格证明，还须通过评审才能取得高级资格。',
    conditions: [
      '初级，符合一项即可｜高中或中专加 4 年社会工作，大专社工专业加 2 年，社工本科应届或已获本科及以上学历学位，其他专业大专加 4 年，或其他专业本科及以上加 2 年。',
      '中级，符合一项即可｜高中或中专学历且取得初级证后再做社工满 6 年。或按社工专业的大专、本科、硕士、博士分别达到 4、3、1、0 年。其他专业同层级学历的年限相应增加 2 年。',
      '高级，须同时满足｜具备规定的职业道德和政治条件，具有本科或以上学历或学位，取得社会工作师中级资格后从事社会工作满 5 年，计至报名年度年底。',
      '报名地与材料｜通常按工作地或居住地报考。备好学历学位信息及相关社会工作年限材料，使用境外或港澳台学历学位者按要求提供学历认证。',
    ],
    steps: [
      '注册并核验｜进入中国人事考试网的全国专业技术人员资格考试报名平台，上传处理过的证件照，填写并核验学历学位。',
      '选级别、提交材料并缴费｜选初级、中级或高级及考区，填写工作经历，按提示采用告知承诺或提交证明。审核完成后缴费并下载准考证。',
      '参加对应科目｜初级在同一考试年度通过全部科目。中级需在连续 2 个考试年度通过全部科目。高级在当年通过应试科目后取得成绩合格证明。',
      '查询与取证｜在中国人事考试网查成绩，符合初级或中级获证条件的按安排下载证书。高级按当地评审安排另行申请。',
    ],
  ),
  Certificate(
    id: 'internet_marketing',
    name: '互联网营销师职业技能等级',
    category: '职业技能等级',
    purpose: '适合在直播销售、商品选品、视频营销或平台运营岗位中作为技能等级凭证提交，招聘方可核查对应工种和等级。',
    proof: '证明经备案评价机构考核达到该工种的职业技能等级。证书上的工种与等级决定证明范围。',
    conditions: [
      '工种与等级｜工种包括选品员、直播销售员、视频创推员、平台管理员。报名机构必须备案并实际开考对应工种及等级。',
      '五级，2023 版规则示例｜按该规则开考的批次，年满 16 周岁且拟从事相应或相关职业，或年满 16 周岁且已经从事相应或相关职业，可申请五级。',
      '四级，2023 版规则示例｜累计从事相应或相关职业满 5 年，或取得相关五级证书后从事相应或相关职业满 3 年，或取得相应专业的技工院校、中等及以上职业院校或专科及以上普通高校毕业证书（含符合条件的本年度应届毕业生）。',
      '三级及以上｜三级可走累计从业满 10 年、四级取证后从业满 4 年等申报路径。职称、院校培养及更高等级的路径由具体批次公布，不同工种实际开考范围不同。',
    ],
    steps: [
      '查评价机构｜在技能人才评价机构公示查询中选地区，核对机构备案有效期、职业名称、工种、等级及是否面向社会。再选择机构开考批次。',
      '报名审核｜按机构入口提交身份证件、照片、个人申报表，依报名路径准备学历、现有等级证书或工作年限证明。资格审核通过后缴费、领取准考证。',
      '参加评价｜持有效身份证件及准考证参加理论考试和实操。技师、高级技师按批次还需综合评审。国家职业技能标准所列考核项目各项达到 60 分方为合格。',
      '领证验证｜考核合格后由备案评价机构发证，可到技能人才评价证书全国联网查询核对姓名、工种与等级。',
    ],
  ),
  ..._additionalQualifications,
];
