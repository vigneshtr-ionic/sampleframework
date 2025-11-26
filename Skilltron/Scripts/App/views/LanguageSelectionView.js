Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LanguageSelectionView = React.createClass({

    propTypes: {
        user: React.PropTypes.object.isRequired,
        closable: React.PropTypes.bool,
        closeLanguagePopup: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            closable: false
        }
    },

    getInitialState: function () {
        return {
            searchText: "",
            selectedLanguage: Skilltron.app.AppHelper.retrieveUserLanguage() || "en",
            showCloseIcon: this.props.closable
        };
    },

    renderPreferredLanguage: function () {
        var msgTxt = S.getLocaleText("languageSelectionView.userPreferredLanguageLabel");
        var toRender = <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
            <div className="preferred-language">
                <div className="language-header">
                    <div className="language-heading">
                        <b>{S.getLocaleText("languageSelectionView.preferredLanguage")}</b></div>
                    <div className="info-block">
                        <SkilltronUI.util.Tooltip message={msgTxt} position={"bottom"}
                                                  ctrCls={"achiever-tooltip default-cursor"}>
                            <AppIcon iconCls={"icon-info"} ctrCls={"info-icon"}/>
                        </SkilltronUI.util.Tooltip>
                    </div>
                    {this.state.showCloseIcon &&
                    <div className="close-popup" onClick={this.closeLanguagePopup}>
                        <AppIcon iconCls={"corp-close-icon"} ctrCls={"close-icon"} isNewIcon={true}/>
                    </div>
                    }
                </div>
                <div className="language-list">
                    <div className="language-item">
                        <div className="combined-search-ctr">
                            <AppIcon ctrCls={"search-icon"}
                                     iconCls={"icon-search"}
                            />
                            <input type="text"
                                   placeholder={S.getLocaleText("personalisedSkillsView.searchPlaceholderText")}
                                   value={this.state.searchText}
                                   onChange={this.filterSearch}
                            />
                        </div>
                        <div className="selected-language">
                            <AppIcon ctrCls="selected-language-icon" iconCls="icon-correct"/>
                            <div
                                className="language-value">{this.getSelectedLanguage(this.state.selectedLanguage)}</div>
                        </div>
                        <Scrollbars className={"language-container"}>
                            <div className="language-ctr">
                                {this.renderLanguages()}
                            </div>
                        </Scrollbars>
                    </div>
                    <div className="language-description">
                        <div className="text-description">
                            <div className="description-heading">
                                <b className="description-text">{S.getLocaleText("languageSelectionView.languageDescriptionHeading")}</b>
                            </div>
                            <div className="description-text">
                                <ul>
                                    <li>{S.getLocaleText("languageSelectionView.getNotificationTextLabel")}</li>
                                    <li>{S.getLocaleText("languageSelectionView.learningContent")}</li>
                                </ul>
                            </div>
                        </div>
                    </div>
                </div>
                <AppButton buttonCls={"save-button"} buttonLabel={S.getLocaleText("common.saveButton")}
                           clickHandler={this.changeLanguageSelection}/>
            </div>
        </SkilltronUI.util.LocalizedOverlay>
        return toRender;
    },

    filterSearch: function (e) {
        var searchText = e.target.value;
        this.setState({
            searchText: searchText
        }, function () {
            this.renderLanguages();
        });
    },

    renderLanguages: function () {
        var me = this;
        var languageOptions = Skilltron.app.AppHelper.getLanguageOptions();
        var logoConfig = LogoLoader.getLogoConfig();
        if (logoConfig.languages && logoConfig.languages.length > 0) {
            var filteredLangOptions = [];
            logoConfig.languages.forEach(function (language) {
                var languageOption = languageOptions.find(function (langOption) {
                    return language === langOption.lang;
                });
                if (languageOption) {
                    filteredLangOptions.push(languageOption);
                }
            });
            if (filteredLangOptions.length > 0) {
                languageOptions = filteredLangOptions;
            }
        }
        if (me.state.searchText !== "") {
            languageOptions = languageOptions.filter(function (item) {
                return item.display.trim().toLowerCase().includes(me.state.searchText.trim().toLowerCase());
            });
        }
        return languageOptions.map(function (item) {
            return (<div key={item.display} className="language-text-display" onClick={function () {
                me.setSelectedLanguage(item)
            }}> {item.display}</ div>);
        });
    },

    setSelectedLanguage: function (item) {
        this.setState({
            selectedLanguage: item.lang
        });
    },

    changeLanguageSelection: function () {
        var selectedLanguage = this.state.selectedLanguage;
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_CHOSEN_LANGUAGE,null);
        var currentLanguage = this.props.user.userPreferredLanguage, me = this;
        if (currentLanguage !== selectedLanguage || me.props.user.userPreferredLanguage === "") {
            Skilltron.app.SimpleFileHelper.loadLanguageFile(selectedLanguage, function () {
                Skilltron.app.AppHelper.storeUserLanguage(selectedLanguage);
                me.setState({}, function () {
                    me.setPreferredLanguage(selectedLanguage);
                });
            });
        }
    },

    setPreferredLanguage: function () {
        var me = this,
            preferredLanguage = me.state.selectedLanguage;
        Skilltron.app.AppHelper.showLoadingMask();
        var updateUserLanguage = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/updateUserLanguage"),
            parameterString: JSON.stringify({language: preferredLanguage}),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (responseText) {
                window.location.reload();
            }
        });
        Skilltron.app.AppHelper.hideLoadingMask();
        updateUserLanguage.submitRequest();
    },

    getSelectedLanguage: function (selectedLang) {
        var getAllLanguages = Skilltron.app.AppHelper.getLanguageOptions();
        getAllLanguages = getAllLanguages.filter(function (language) {
            return language.lang === selectedLang;
        });

        return getAllLanguages[0].display;
    },

    closeLanguagePopup: function () {
        this.setState({
            selectedLanguage: Skilltron.app.AppHelper.retrieveUserLanguage() || "en"
        }, function () {
            this.props.closeLanguagePopup();
        });
    },

    render: function () {
        return (<div className="language-selection">
                {this.renderPreferredLanguage()}
            </div>
        );
    }
});
