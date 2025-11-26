Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LanguageSelector = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        onLanguageUpdate: React.PropTypes.func,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onLanguageUpdate: Utils.emptyFn
        }
    },

    showLanguageDropdown: function () {
        var logoConfig = LogoLoader.getLogoConfig();
        var selectedLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
        var langOptions = Skilltron.app.AppHelper.getLanguageOptions();
        if (logoConfig.languages && logoConfig.languages.length > 0) {
            var filteredLangOptions = [];
            logoConfig.languages.forEach(function (language) {
                var languageOption = langOptions.find(function (langOption) {
                    return language === langOption.lang;
                });
                if (languageOption) {
                    filteredLangOptions.push(languageOption);
                }
            });
            if (filteredLangOptions.length > 0) {
                langOptions = filteredLangOptions;
            }
        }

        var optionRenderer = function (dropdownItem) {
            return (
                <div className={"user-context-item "}>
                    {dropdownItem.lang === selectedLanguage &&
                    <AppIcon ctrCls="selected-language-icon" iconCls="icon-correct"/>}
                    <div className="item-text">{dropdownItem.display}</div>
                </div>);
        };

        var displayRenderer = function () {
            return "";
        };

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };

        return <div onClick={catchClickEvent}
                    className="user-profile-dropdown-container user-language-dropdown-container">
            <SelectControl name="form-field-name" className={""}
                           ref={"languageDropdownBox"} value={""} optionRenderer={optionRenderer}
                           valueRenderer={displayRenderer} searchable={false}
                           clearable={false} options={langOptions}
                           onChange={this.changeLanguageSelection}/>
        </div>
    },

    changeLanguageSelection: function (selectedLanguage) {
        var currentLanguage = Skilltron.app.AppHelper.retrieveUserLanguage(), me = this;
        if (currentLanguage !== selectedLanguage.lang) {
            Skilltron.app.SimpleFileHelper.loadLanguageFile(selectedLanguage.lang, function () {
                Skilltron.app.AppHelper.storeUserLanguage(selectedLanguage.lang);
                me.setState({}, function () {
                    me.props.onLanguageUpdate(selectedLanguage.lang);
                });
            });
        }
    },

    triggerLanguageOptionDropDown: function (e) {
        var dropdown = this.refs.languageDropdownBox;
        dropdown.handleMouseDown(e);
    },

    render: function () {
        var logoConfig = LogoLoader.getLogoConfig();
        if (logoConfig.languages && logoConfig.languages.length === 0) { // If no languages are configured (ie []), then skip render of lang selector dropdown
            return null;
        }

        var selectedLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
        return (
            <div className={"language-selection " + this.props.ctrCls}
                 title={S.getLocaleText("topBar.tooltipMessagess.changeLanguage")}
                 onClick={this.triggerLanguageOptionDropDown}>
                <AppIcon ctrCls="language-selection-icon" iconCls="icon-multi-language" isNewIcon={true}/>
                <div className="language-text">{selectedLanguage}</div>
                {this.showLanguageDropdown()}
            </div>);
    }
});
