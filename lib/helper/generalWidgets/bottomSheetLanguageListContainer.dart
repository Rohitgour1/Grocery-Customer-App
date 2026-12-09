import 'package:project/helper/utils/generalImports.dart';

class BottomSheetLanguageListContainer extends StatefulWidget {
  BottomSheetLanguageListContainer({Key? key}) : super(key: key);

  @override
  State<BottomSheetLanguageListContainer> createState() =>
      _BottomSheetLanguageListContainerState();
}

class _BottomSheetLanguageListContainerState
    extends State<BottomSheetLanguageListContainer> {
  late String _selectedLanguageId;

  @override
  void initState() {
    super.initState();
    _selectedLanguageId = Constant.session.getData(
      SessionManager.keySelectedLanguageId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, _) {
        final languages = languageProvider.languageList?.data ?? languageProvider.languages;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: Constant.size15,
              vertical: Constant.size10,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(top: 4, bottom: 12),
                    decoration: BoxDecoration(
                      color: context.colors.borderDefault,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Center(
                  child: CustomTextLabel(
                    jsonKey: changeLanguageLabel,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium!.merge(
                      TextStyle(
                        color: context.colors.foregroundPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                getSizedBox(height: 12),
                if (languageProvider.languageState == LanguageState.loaded ||
                    languageProvider.languageState == LanguageState.updating) ...[
                  for (int index = 0; index < languages.length; index++) ...[
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        setState(() {
                          _selectedLanguageId = languages[index].id.toString();
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(
                                  start: Constant.size10,
                                ),
                                child: CustomTextLabel(
                                  text:
                                      "${languages[index].displayName == 'null' || languages[index].displayName == null || languages[index].displayName!.isEmpty ? languages[index].name : languages[index].displayName} - ${languages[index].code?.toUpperCase()}",
                                ),
                              ),
                            ),
                            CustomRadio(
                              inactiveColor: context.colors.foregroundPrimary,
                              activeColor: context.colors.brandBackgroundDefault,
                              value: _selectedLanguageId,
                              groupValue: languages[index].id.toString(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedLanguageId = languages[index].id.toString();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  getSizedBox(height: 16),
                  gradientBtnWidget(
                    context,
                    10,
                    callback: () {
                      final currentLangId = Constant.session.getData(
                        SessionManager.keySelectedLanguageId,
                      );
                      // If the active language is selected and translations exist, close without network call
                      if (_selectedLanguageId == currentLangId &&
                          languageProvider.currentLanguage.isNotEmpty) {
                        Navigator.pop(context);
                        return;
                      }

                      Map<String, String> params = {};
                      params[ApiAndParams.system_type] = "1";
                      params[ApiAndParams.id] = _selectedLanguageId;
                      languageProvider
                          .getLanguageDataProvider(
                            params: params,
                            context: context,
                          )
                          .then((value) {
                            // Update FCM token with new language_id
                            String fcmToken = Constant.session.getData(
                              SessionManager.keyFCMToken,
                            );
                            // Get admin_lang_id_for_fcm from selected language
                            String adminLangIdForFcm = "";
                            for (var lang in languages) {
                              if (lang.id.toString() == _selectedLanguageId) {
                                adminLangIdForFcm = lang.adminLangIdForFcm ?? "";
                                break;
                              }
                            }
                            // Save admin_lang_id_for_fcm to session
                            Constant.session.setData(
                              SessionManager.keyAdminLangIdForFcm,
                              adminLangIdForFcm,
                              false,
                            );
                            if ((Constant.session.isUserLoggedIn()) &&
                                (fcmToken.isNotEmpty &&
                                    adminLangIdForFcm.isNotEmpty)) {
                              updateFcmToken(
                                context: context,
                                params: {
                                  ApiAndParams.fcmToken: fcmToken,
                                  ApiAndParams.languageId: adminLangIdForFcm,
                                },
                              );
                            }
                            // Refresh all bottom bar pages after language change
                            context
                                .read<HomeMainScreenProvider>()
                                .refreshAllPages();
                            Navigator.pop(context);
                          });
                    },
                    otherWidgets:
                        (languageProvider.languageState == LanguageState.updating)
                        ? const CircularProgressIndicator(color: Colors.white)
                        : CustomTextLabel(
                            jsonKey: changeLabel,
                            softWrap: true,
                            style: AppTypography.bodyLarge.copyWith(
                              color: Colors.white,
                            ),
                          ),
                  ),
                  getSizedBox(height: 10),
                ] else if (languageProvider.languageState == LanguageState.loading) ...[
                  for (int i = 0; i < 4; i++)
                    CustomShimmer(
                      height: 26,
                      width: double.maxFinite,
                      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                    ),
                  getSizedBox(height: 16),
                  const CustomShimmer(height: 55, width: double.maxFinite),
                  getSizedBox(height: 10),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
