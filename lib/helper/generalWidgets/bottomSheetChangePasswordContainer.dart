import 'package:project/helper/utils/generalImports.dart';

class BottomSheetChangePasswordContainer extends StatefulWidget {
  BottomSheetChangePasswordContainer({Key? key}) : super(key: key);

  @override
  State<BottomSheetChangePasswordContainer> createState() =>
      _BottomSheetChangePasswordContainerState();
}

class _BottomSheetChangePasswordContainerState
    extends State<BottomSheetChangePasswordContainer> {
  final TextEditingController editOldPasswordTextEditingController =
      TextEditingController();
  final TextEditingController editPasswordTextEditingController =
      TextEditingController();
  final TextEditingController editConfirmPasswordTextEditingController =
      TextEditingController();
  Future<bool> fieldValidation() async {
    bool checkInternet = await checkInternetConnection();
    if (!checkInternet) {
      showMessage(
        context,
        getTranslatedValue(context, checkInternetLabel),
        MessageType.warning,
      );
      return false;
    } else {
      String? oldpasswordValidate = await emptyValidation(
        editOldPasswordTextEditingController.text,
      );

      String? passwordValidate = await emptyValidation(
        editPasswordTextEditingController.text,
      );

      if (passwordValidate == "") {
        showMessage(
          context,
          getTranslatedValue(context, enterValidPasswordLabel),
          MessageType.warning,
        );
        return false;
      } else if (oldpasswordValidate == "") {
        showMessage(
          context,
          getTranslatedValue(context, enterValidPasswordLabel),
          MessageType.warning,
        );
        return false;
      } else if (editPasswordTextEditingController.text.length <= 5) {
        showMessage(
          context,
          getTranslatedValue(context, passwordTooShortLabel),
          MessageType.warning,
        );
        return false;
      } else if (editPasswordTextEditingController.text !=
          editConfirmPasswordTextEditingController.text) {
        showMessage(
          context,
          getTranslatedValue(context, passwordConfirmMismatchLabel),
          MessageType.warning,
        );
        return false;
      } else {
        return true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // No theme listener here: colours come from the ambient theme, which
    // rebuilds this sheet on its own. The Consumer that used to wrap this
    // never read its own value.
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: Constant.size10,
        end: Constant.size10,
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          getSizedBox(height: 20),
          Center(
            child: CustomTextLabel(
              jsonKey: changePasswordLabel,
              softWrap: true,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium!.merge(
                TextStyle(color: context.colors.foregroundPrimary),
              ),
            ),
          ),
          getSizedBox(height: 10),
          ChangeNotifierProvider<PasswordShowHideProvider>(
            create: (context) => PasswordShowHideProvider(),
            child: Consumer<PasswordShowHideProvider>(
              builder: (context, provider, child) {
                return editBoxWidget(
                  context,
                  editOldPasswordTextEditingController,
                  (value) => emptyValidation(value),
                  getTranslatedValue(context, oldPasswordLabel),
                  getTranslatedValue(context, enterValidPasswordLabel),
                  floatingLabelBehavior: FloatingLabelBehavior.never,
                  maxLines: 1,
                  obscureText: provider.isPasswordShowing(),
                  tailIcon: GestureDetector(
                    onTap: () {
                      provider.togglePasswordVisibility();
                    },
                    child: defaultImg(
                      image: provider.isPasswordShowing()
                          ? AppAssets.hidePasswordIcon
                          : AppAssets.showPasswordIcon,
                      iconColor: context.colors.foregroundTertiary,
                      width: 13,
                      height: 13,
                      padding: EdgeInsetsDirectional.all(12),
                    ),
                  ),
                  optionalTextInputAction: TextInputAction.done,
                  TextInputType.text,
                );
              },
            ),
          ),
          SizedBox(height: Constant.size15),
          ChangeNotifierProvider<PasswordShowHideProvider>(
            create: (context) => PasswordShowHideProvider(),
            child: Consumer<PasswordShowHideProvider>(
              builder: (context, provider, child) {
                return editBoxWidget(
                  context,
                  editPasswordTextEditingController,
                  (value) => emptyValidation(value),
                  getTranslatedValue(context, createPasswordHintLabel),
                  getTranslatedValue(context, enterValidPasswordLabel),
                  floatingLabelBehavior: FloatingLabelBehavior.never,
                  maxLines: 1,
                  obscureText: provider.isPasswordShowing(),
                  tailIcon: GestureDetector(
                    onTap: () {
                      provider.togglePasswordVisibility();
                    },
                    child: defaultImg(
                      image: provider.isPasswordShowing()
                          ? AppAssets.hidePasswordIcon
                          : AppAssets.showPasswordIcon,
                      iconColor: context.colors.foregroundTertiary,
                      width: 13,
                      height: 13,
                      padding: EdgeInsetsDirectional.all(12),
                    ),
                  ),
                  optionalTextInputAction: TextInputAction.done,
                  TextInputType.text,
                );
              },
            ),
          ),
          SizedBox(height: Constant.size15),
          ChangeNotifierProvider<PasswordShowHideProvider>(
            create: (context) => PasswordShowHideProvider(),
            child: Consumer<PasswordShowHideProvider>(
              builder: (context, provider, child) {
                return editBoxWidget(
                  context,
                  editConfirmPasswordTextEditingController,
                  (value) => emptyValidation(value),
                  getTranslatedValue(context, confirmPasswordLabel),
                  getTranslatedValue(context, enterValidConfirmPasswordLabel),
                  floatingLabelBehavior: FloatingLabelBehavior.never,
                  maxLines: 1,
                  obscureText: provider.isPasswordShowing(),
                  tailIcon: GestureDetector(
                    onTap: () {
                      provider.togglePasswordVisibility();
                    },
                    child: defaultImg(
                      image: provider.isPasswordShowing()
                          ? AppAssets.hidePasswordIcon
                          : AppAssets.showPasswordIcon,
                      iconColor: context.colors.foregroundTertiary,
                      width: 13,
                      height: 13,
                      padding: EdgeInsetsDirectional.all(12),
                    ),
                  ),
                  optionalTextInputAction: TextInputAction.done,
                  TextInputType.text,
                );
              },
            ),
          ),
          SizedBox(height: Constant.size15),
          Consumer<UserProfileProvider>(
            builder: (context, userProfileProvider, _) {
              return Padding(
                padding: EdgeInsetsDirectional.only(
                  start: Constant.size10,
                  end: Constant.size10,
                  bottom: Constant.size10,
                ),
                child: gradientBtnWidget(
                  context,
                  Constant.size10,
                  callback: () async {
                    if (await fieldValidation() == true) {
                      await context
                          .read<UserProfileProvider>()
                          .changePasswordProvider(
                            context: context,
                            params: {
                              ApiAndParams.oldPassword:
                                  editOldPasswordTextEditingController.text,
                              ApiAndParams.newPassword:
                                  editPasswordTextEditingController.text,
                              ApiAndParams.newPasswordConfirmation:
                                  editConfirmPasswordTextEditingController.text
                                      .toString(),
                            },
                          )
                          .then((value) {
                            if (value[ApiAndParams.status].toString() == "1") {
                              showMessage(
                                context,
                                getTranslatedValue(
                                  context,
                                  value[ApiAndParams.message].toString(),
                                ),
                                MessageType.warning,
                              );
                              Navigator.pop(context);
                            } else {
                              showMessage(
                                context,
                                getTranslatedValue(
                                  context,
                                  value[ApiAndParams.message].toString(),
                                ),
                                MessageType.warning,
                              );
                              setState(() {});
                            }
                          });
                    }
                  },
                  otherWidgets:
                      userProfileProvider.profileState == ProfileState.loading
                      ? Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : CustomTextLabel(
                          jsonKey: updateLabel,
                          softWrap: true,
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.white,
                          ),
                        ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
