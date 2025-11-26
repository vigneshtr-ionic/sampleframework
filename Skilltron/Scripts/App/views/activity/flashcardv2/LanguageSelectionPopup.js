import React from "react";
import withModal from "../../../components/hoc/modal/withModal";
import TranslationApiHelper from "../../../helpers/TranslationApiHelper";

class LanguageSelectionPopup extends React.Component {

    constructor(props) {
        super(props);
        const [languageOptions, additionalLanguages] = TranslationApiHelper.getLanguageOptions(this.props.user);
        let [allowedLanguages, allowedLanguageMap] = this.getAllowedLanguageForInitialState(languageOptions, additionalLanguages);
        //get the allowed language as per the sort order
        let allowedLanguageOptions = allowedLanguages.map(langCode => allowedLanguageMap[langCode]);
        let userPrefVoice = Skilltron.app.AppHelper.retrieveTextToSpeechPreference();
        let languageCode = props.languageCode;
        let voiceId = allowedLanguageOptions[0]['voices'][0].id;

        if (!props.voiceId && !!userPrefVoice) {
            voiceId = userPrefVoice.voiceId;
            languageCode = userPrefVoice.languageCode;
        } else if (!!props.voiceId) {
            voiceId = props.voiceId;
        }

        if (!this.getVoice(voiceId, allowedLanguageOptions)) {
            voiceId = allowedLanguageOptions[0]['voices'][0].id;
        }

        allowedLanguageOptions = allowedLanguageOptions.map(language => {
            return {
                ...language,
                audioPlayer: null,
                filename: '',
                audioBlob: null,
            }
        })

        const allowedContentLanguages = TranslationApiHelper.getAvailableLanguages(languageOptions, this.props.user);
        allowedLanguageOptions = allowedLanguageOptions.filter(lang => {
            const skilltronLangCode = TranslationApiHelper.getSkilltronLangCodeForAzure(lang?.languageCode);
            return allowedContentLanguages.includes(skilltronLangCode) || lang?.isDefault;
        })

        allowedLanguageOptions.map(lang => {
            lang.selectedVoice = {
                label: `${lang?.voices[0]?.name}, ${lang?.voices[0]?.gender}`,
                value: lang?.voices[0]?.id
            }
        })

        this.state = {
            selectedLanguage: this.getLanguage(voiceId, languageCode, allowedLanguageOptions),
            selectedVoice: this.getVoice(voiceId, allowedLanguageOptions),
            text: props.text || this.getDefaultText(this.getVoice(voiceId, allowedLanguageOptions)),
            isProcessing: false,
            audioPlayer: null,
            filename: '',
            audioBlob: null,
            isDefaultText: !props.text,
            languageOptions: allowedLanguageOptions,
            languageSearchValue: ""
        };
    }

    getAllowedLanguageForInitialState = (languageOptions, additionalLanguages) => {
        let allowedLanguages = this.props.config['allowedLanguages'] || [];
        if(allowedLanguages.length === 0){
            allowedLanguages = languageOptions.map(language =>  language['languageCode']);
        }
        let allowedLanguageMap = languageOptions.concat(additionalLanguages)
            .filter(lang => allowedLanguages.indexOf(lang['languageCode']) > -1)
            .reduce((prev, curr) => {
                prev[curr['languageCode']] = curr;
                return prev;
            }, {});
        return [allowedLanguages, allowedLanguageMap];
    }

    persistUserLanguagePreference = (pref) => {
        Skilltron.app.AppHelper.storeTextToSpeechPreference(pref);
    }

    getLanguage = (voiceId, languageCode, languageOptions) => {
        var selectedLanguages = languageOptions.filter(l => l.languageCode === languageCode);
        if (selectedLanguages.length > 0) {
            return selectedLanguages[0];
        }
        return languageOptions.filter(l => {
            return l.voices.filter(v => {
                return v.id == voiceId
            }).length > 0;
        })[0];
    }

    getVoice = (voiceId, languageOptions) => {
        return languageOptions.reduce((voices, l) => voices.concat(l.voices), [])
            .filter(v => v.id == voiceId)[0];
    }

    componentDidCatch = () => {
        this.setState({
            languageSearchValue: ""
        })
    }

    componentWillUnmount = () => {
        this.state.languageOptions.forEach(language => {
            if (!!language?.audioPlayer) {
                language?.audioPlayer?.pause();
                language?.audioPlayer?.off();
                language?.audioPlayer?.unload();
            }
        })
    }

    getDefaultText = (selectedVoice) => {
        if(!!selectedVoice?.defaultText){
            return selectedVoice['defaultText'];
        }
        //NOTE: do not externalize this. As the defaultText is empty only for English. 
        //Other languages have default text in respective languages. 
        return "Hi, My name is {0}. I can read any text you type here.".format(selectedVoice['name']);
    }

    listenToSpeech = (index) => {
        let isPlaying = this.state.languageOptions.find(lang => lang?.audioPlayer != null && lang?.audioPlayer?.playing());
        if(isPlaying != null){
            this.togglePlayer();
        }
        let tokenId = new Date().valueOf();
        let languageOption = [...this.state.languageOptions];
        let selectedVoice = languageOption[index]?.voices?.find(voice => voice.id.toLowerCase() == languageOption[index]?.selectedVoice?.value.toLowerCase())
        this.setState({
            isProcessing: true,
            tokenId: tokenId
        }, () => {
            let voiceId = this.state.languageOptions[index]?.selectedVoice?.value;
            let languageCode = this.state.languageOptions[index].languageCode;
            let text = this.getDefaultText(selectedVoice);
            const speechServiceProvider = this.props.user.getTextToSpeechProvider();
            let generateSpeechOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/convertToAudio"),
                parameterString: JSON.stringify({
                    text: TranslationApiHelper.getSSML(text, speechServiceProvider),
                    voiceId: voiceId,
                    languageCode: languageCode,
                    providerType: speechServiceProvider
                }),
                callback: (data) => {
                    this.setAudioPlayer(data, index, generateSpeechOperation)
                }
            });
            generateSpeechOperation.submitRequest({responseType: 'arraybuffer'});
        });
    }

    setAudioPlayer = (data, index, generateSpeechOperation) => {
        // if (tokenId != this.state.tokenId) {
        //     return;
        // }
        if (this.state.audioPlayer) {
            this.state.audioPlayer.off();
            this.state.audioPlayer.unload();
        }
        let blob = new Blob([data], {type: 'audio/mpeg'});
        let url = URL.createObjectURL(blob);
        let filename = generateSpeechOperation.getResponseHeader('Content-Disposition').match('.*filename=([^;]*)')[1];
        let player = new Howl({
            src: [url],
            autoplay: true,
            format: 'mp3'
        });
        player.once('play', () => {
            this.setState({});
        });
        player.on('end', () => {
            this.setState({});
        });
        let languageOption = [...this.state.languageOptions];
        let selectedVoice = languageOption[index]?.voices?.find(voice => voice.id.toLowerCase() == languageOption[index]?.selectedVoice?.value.toLowerCase())
        languageOption[index] = {
            ...languageOption[index],
            filename: filename,
            audioBlob: blob,
            audioPlayer: player,
            audioLanguageCode: languageOption[index].languageCode,
            audioVoiceId: languageOption[index].selectedVoice.value,
            audioText: this.getDefaultText(selectedVoice)
        } 
        this.setState({
            isProcessing: false,
            languageOptions: languageOption,
            text: this.getDefaultText(selectedVoice)
        });
    }

    togglePlayer = () => {
        this.state.languageOptions.forEach(lang => {
            let audioPlayer = lang?.audioPlayer;
            if(!audioPlayer){
                return;
            }
            if (audioPlayer.playing()) {
                audioPlayer.pause();
            }
            this.setState({});
        })
    }

    renderAlert = () => {
        return <div className="alert-container">
            <AppIcon iconCls="icon-info-alert" isNewIcon={true}/>
            <div>{S.getLocaleText("flashCardView.voiceUploadedManualy")}</div>
        </div>
    }

    renderTranslateFrom = () => {
        let translatedLanguages = [];
        const contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(language => language.lang == this.props.activity.contentLanguage)
        contentLanguage && translatedLanguages.push(contentLanguage?.lang);
        this.props.activities.forEach(activity => {
            let metaData = activity?.metaInformation ? JSON.parse(activity.metaInformation) : {};
            if (metaData.isTranslated && activity.groupId === this.props.activity.groupId && activity.volume > 0) {
                translatedLanguages.push(activity.contentLanguage);
            }
        });
        const filteredLanguages = this.props.availableLanguages.filter(lang => translatedLanguages.includes(lang.value))
        return <div className="translate-select">
            <p>{S.getLocaleText("flashCardView.translateFrom")}</p>
            <SkilltronUI.util.VirtualizedDropdown
                clearable={false}
                searchable={true}
                value={this.props.selectedFromLanguage}
                backspaceToRemoveMessage={""}
                placeholder={S.getLocaleText("common.selectLabel")}
                onChange={this.props.onTranslateFromChange}
                options={filteredLanguages}
                menuPosition={'bottom'}
            />
        </div>
    }

    renderTranslateTo = () => {
        let filteredLanguages = this.props.availableLanguages.filter(lang => lang.value !== this.props.selectedFromLanguage.value)
        return <div className="translate-select max-scroll">
            <p>{S.getLocaleText("flashCardView.translateTo")}</p>
            <SkilltronUI.util.VirtualizedDropdown
                clearable={false}
                searchable={true}
                value={this.props.selectedToLanguages}
                closeMenuOnSelect={false}
                multi={true}
                backspaceToRemoveMessage={""}
                placeholder={S.getLocaleText("common.selectLabel")}
                onChange={this.props.onTranslateToChange}
                options={filteredLanguages}
                menuPosition={'bottom'}
            />
        </div>
    }

    renderTranslationBox = () => {
        return <div className="translation-ctr">            
            <p className="selection-heading">{S.getLocaleText("flashCardView.translation")} </p>
            <div className="language-selection-box no-scroll">
                {this.renderTranslateFrom()}
                {this.renderTranslateTo()}
            </div>
        </div>
    }

    onLanguageSearchChange = (searchText) => {
        this.setState({
            languageSearchValue: searchText
        })
    }

    renderSearchBox = () => {
        return <div className="searchbox-ctr">
            <SkilltronUI.util.ActionInput
                ctrCls="input-item waitlist-input"
                value={this.state.languageSearchValue}
                placeholder={S.getLocaleText("common.search")}
                onChange={this.onLanguageSearchChange}/>
            <AppIcon iconCls="search-icon" isNewIcon={true} />
        </div>
    }

    renderAvailableSelectBox = () => {
        let languageList = [];
        this.state.languageOptions.forEach(language => {
            if (language?.languageName?.toLowerCase()?.includes(this.state.languageSearchValue?.toLowerCase()?.trim())) {
                languageList.push(language?.languageCode);
            }
        });
        return <ul>
            {languageList.length > 0 ? this.state.languageOptions?.map((language, index) => {
                let dropdownItems = language?.voices?.map(voice =>  ({
                    value: voice.id, 
                    label: `${voice.name}, ${voice.gender}`
                }));
                let hideLanguage = languageList.contains(language?.languageCode)
                return <li 
                        className={"available-language-select {0}".format(!hideLanguage ? "hide-item" : "")} 
                        key={index}
                >
                    <p>
                        {language.languageName} 
                        {(language.value == this.props.user.userPreferredLanguage && "(default language)")}
                    </p>
                    <SkilltronUI.util.VirtualizedDropdown
                        key={new Date().valueOf()}
                        clearable={false}
                        searchable={true}
                        value={language?.selectedVoice}
                        backspaceToRemoveMessage={""}
                        placeholder={S.getLocaleText("common.selectLabel")}
                        onChange={(value) => this.onAvailableLanguageChange(value, index)}
                        options={dropdownItems}
                        menuPosition={'bottom'}
                    />
                    <AppButton 
                        buttonCls="select-play-icon"
                        buttonIconCls={language?.audioPlayer?.playing() ? "pause-icon" : "play-icon"}
                        isNewIcon={true}
                        clickHandler={() => 
                            language?.audioPlayer?.playing() ? this.togglePlayer() : this.listenToSpeech(index)
                        }
                    />
                </li>
            }) : <p className="no-language-found">{S.getLocaleText("flashCardView.noLanguageFound")}</p>}
        </ul>
    }

    onAvailableLanguageChange = (value, index) => {
        let languageOption = [...this.state.languageOptions];
        languageOption[index].selectedVoice = value;
        this.setState({
            languageOptions: languageOption
        }) 
    }

    renderAvailableLanguagesBox = () => {
        return <div className="translation-ctr">
            <p className="selection-heading">
                {S.getLocaleText("flashCardView.availableLanguage")}
                <SkilltronUI.util.Tooltip
                    message={S.getLocaleText("flashCardView.referenceOnly")} 
                    position={"right"}
                    ctrCls={"black-tooltip"}
                >
                    <AppIcon iconCls="corp-info-icon" isNewIcon={true} />
                </SkilltronUI.util.Tooltip>
            </p>
            <div className="available-language-ctr language-selection-box"> 
                <Scrollbars>
                    {this.renderSearchBox()}
                    {this.renderAvailableSelectBox()}
                </Scrollbars>
            </div>
        </div>
    }

    renderBody = () => {
        return <div className="language-selection-popup">
            {this.renderAlert()}
            <div  className="language-selection-ctr">
                {this.renderTranslationBox()}
                {this.renderAvailableLanguagesBox()}
            </div>
        </div>
    }

    render () {
        return this.renderBody();
    }
}

LanguageSelectionPopup.propTypes = {
    availableLanguages: React.PropTypes.array,
    onSearchChange: React.PropTypes.func,
    onTranslateFromChange: React.PropTypes.func,
    onTranslateToChange: React.PropTypes.func,
    config: React.PropTypes.object,
    text: React.PropTypes.string,
    voiceId: React.PropTypes.string,
    user: React.PropTypes.object,
    selectedToLanguages: React.PropTypes.array,
    selectedFromLanguage: React.PropTypes.object,
    activities: React.PropTypes.array,
    activity: React.PropTypes.object
}

LanguageSelectionPopup.defaultProps = {
    availableLanguages: [],
    onSearchChange: Utils.emptyFn,
    onTranslateFromChange: Utils.emptyFn,
    onTranslateToChange: Utils.emptyFn,
    selectedToLanguages: [],
    selectedFromLanguage: {},
    config: {},
    text: "",
    voiceId: "",
    user: {},
    activities: [],
    activity: {}
}

export default withModal(LanguageSelectionPopup, "progress-popup-ctr language-selection-popup-ctr");