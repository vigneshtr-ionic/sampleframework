import TranslationApiHelper from "../../../helpers/TranslationApiHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.TextToSpeechCreationView = React.createClass({
    propTypes: {
        onSave: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        config: React.PropTypes.object,
        text: React.PropTypes.string,
        voiceId: React.PropTypes.string,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            onSave: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            text: '',
            voiceId: '',
            config: {},
            user: {}
        }
    },

    persistUserLanguagePreference: function(pref){
        Skilltron.app.AppHelper.storeTextToSpeechPreference(pref);
    },

    getUserLanguagePreference: function(){
        return Skilltron.app.AppHelper.retrieveTextToSpeechPreference();
    },

    getInitialState: function () {
        const [languageOptions, additionalLanguages] = TranslationApiHelper.getLanguageOptions(this.props.user);
        var allowedLanguages = this.props.config['allowedLanguages'] || [];
        if(allowedLanguages.length === 0){
            allowedLanguages = languageOptions.map(function(l){return l['languageCode']});
        }
        var allowedLanguageMap = languageOptions.concat(additionalLanguages)
            .filter(function(l){ return allowedLanguages.indexOf(l['languageCode']) > -1; })
            .reduce(function(prev, curr){
                prev[curr['languageCode']] = curr;
                return prev;
            }, {});
        //get the allowed language as per the sort order
        var allowedLanguageOptions = allowedLanguages.map(function(lcode) {
            return allowedLanguageMap[lcode];
        });
        const allowedContentLanguages = TranslationApiHelper.getAvailableLanguages(languageOptions, this.props.user);
        allowedLanguageOptions = allowedLanguageOptions.filter(lang => {
            const skilltronLangCode = TranslationApiHelper.getSkilltronLangCodeForAzure(lang?.languageCode);
            return allowedContentLanguages.includes(skilltronLangCode) || lang?.isDefault;
        })

        var userPrefVoice = this.getUserLanguagePreference();
        var languageCode = this.props.languageCode;
        var voiceId = allowedLanguageOptions[0]['voices'][0].id;
        if(!this.props.voiceId && !!userPrefVoice){
            voiceId = userPrefVoice.voiceId;
            languageCode = userPrefVoice.languageCode;
        }else if(!!this.props.voiceId) {
            voiceId = this.props.voiceId;
        }

        if(!this.getVoice(voiceId, allowedLanguageOptions)){
            voiceId = allowedLanguageOptions[0]['voices'][0].id;
        }

        return {
            selectedLanguage: this.getLanguage(voiceId, languageCode, allowedLanguageOptions),
            selectedVoice: this.getVoice(voiceId, allowedLanguageOptions),
            text: this.props.text || this.getDefaultText(this.getVoice(voiceId, allowedLanguageOptions)),
            isProcessing: false,
            isDirty: false,
            audioPlayer: null,
            filename: '',
            audioBlob: null,
            isDefaultText: !this.props.text,
            saving: false,
            languageOptions: allowedLanguageOptions
        };
    },

    getLanguage: function(voiceId, languageCode, languageOptions){
        var selectedLanguages = languageOptions.filter(function(l){
            return l.languageCode === languageCode;
        });
        if(selectedLanguages.length > 0){
            return selectedLanguages[0];
        }
        return languageOptions.filter(function(l){
            return l.voices.filter(function(v){
                return v.id == voiceId
            }).length > 0;
        })[0];
    },

    getVoice: function(voiceId, languageOptions){
        return languageOptions.reduce(function(voices, l){ return voices.concat(l.voices);}, [])
            .filter(function(v){ return v.id == voiceId; })[0];
    },

    render: function() {
        var dropdownItems = this.state.languageOptions.map(function(l){ return { language: l, display: l['languageName'] }});
        var selectedLangIndex = this.state.languageOptions.indexOf(this.state.selectedLanguage);
        var audioPlayer = this.state.audioPlayer;
        return (
            <div className="tts-popup-overlay">
                <div className="tts-popup-container">
                    <AppButton buttonCls="popup-close-button"
                            buttonIconCls="icon-wrong"
                            clickHandler={this.props.onCancel}/>
                    <Scrollbars>
                        {/* Heading and description */}
                        <span className="tts-title">{S.getLocaleText("flashCardView.textToSpeechTitle")}</span>
                        <span className="tts-subtitle">{S.getLocaleText("flashCardView.textToSpeechSubTitle")}</span>
                        <span className="tts-description">{S.getLocaleText("flashCardView.textToSpeechDescription")}</span>

                        {/* Text input section */}
                        <textarea className="tts-text-source"
                                maxLength={3000}
                                value={this.state.text}
                                onChange={this.setText} />

                        {/* Text info and reset action buttons */}
                        <div className="tts-text-info-container">
                            <span className="tts-remaining-char">{S.getLocaleText("flashCardView.charactersLeftLabel").format(3000 - this.state.text.length)}</span>
                            <div className="tts-text-action-buttons">
                                <span className="tts-default-text-button"
                                    onClick={this.setDefaultText}>{S.getLocaleText("flashCardView.showDefaultTextLabel")}</span>
                                <span className="tts-clear-text"
                                    onClick={this.clearText}>
                                    <span></span>
                                    <span>{S.getLocaleText("flashCardView.clearTextLabel")}</span>
                                </span>
                            </div>
                        </div>

                        {/* Language and voice selection */}
                        <div className="tts-lang-voice-selection-container">
                            <div className="tts-lang-selection">
                                <span>{S.getLocaleText("flashCardView.languageAndRegionLabel")}</span>
                                <SkilltronUI.util.Dropdown items={dropdownItems}
                                                        defaultItemIndex={selectedLangIndex}
                                                        onSelect={this.changeLanguage}
                                                        ctrCls={dropdownItems.length > 3 ? "up" : "down"} />
                            </div>
                            <div className="tts-voice-selection-container">
                                <span>{S.getLocaleText("flashCardView.voiceLabel")}</span>
                                <div className="tts-voice-options">
                                    {this.getVoiceOptions()}
                                </div>
                            </div>
                        </div>

                        {/* Primary action buttons */}
                        <div className="tts-action-buttons">
                            <AppButton  buttonCls="tts-listen secondary-button"
                                        disabled={this.state.isProcessing || (this.state.text.length === 0)}
                                        buttonLabel={
                                            this.state.isProcessing
                                            ? S.getLocaleText("flashCardView.loadingSpeech")
                                            : S.getLocaleText(
                                                audioPlayer && audioPlayer.playing()
                                                ? "flashCardView.stopSpeech"
                                                : "flashCardView.listenToSpeech"
                                            )}
                                        buttonIconCls="icon-play_s"
                                        clickHandler={this.listenToSpeech}/>

                            <AppButton  buttonCls="tts-cancel secondary-button"
                                        buttonLabel="common.cancelButton"
                                        clickHandler={this.props.onCancel}/>

                            <AppButton  buttonCls="tts-save"
                                        buttonLabel={this.state.saving ? "flashCardView.saveAudioInProgress" : "flashCardView.saveAndAddButtonLabel"}
                                        disabled={this.state.audioBlob == null || this.state.saving}
                                        clickHandler={this.saveAudio}/>

                        </div>
                    </Scrollbars>
                </div>
            </div>
        );
    },

    setText: function(e){
        this.state.audioPlayer && this.state.audioPlayer.pause();
        this.setState({
            text: e.target.value,
            isDirty: true,
            isDefaultText: false
        });
    },

    componentWillUnmount: function() {
        if(!!this.state.audioPlayer){
            this.state.audioPlayer.pause();
            this.state.audioPlayer.off();
            this.state.audioPlayer.unload();
        }
    },

    setDefaultText: function(){
        this.state.audioPlayer && this.state.audioPlayer.pause();
        this.setState({
            text: this.getDefaultText(this.state.selectedVoice),
            isDefaultText: true,
            isDirty: true
        });
    },

    getDefaultText: function(selectedVoice){
        if(!!selectedVoice['defaultText']){
            return selectedVoice['defaultText'];
        }
        //NOTE: do not externalize this. As the defaultText is empty only for English. 
        //Other languages have default text in respective languages. 
        return "Hi, My name is {0}. I can read any text you type here.".format(selectedVoice['name']);
    },

    clearText: function(){
        this.setState({
            text: ''
        });
    },

    listenToSpeech: function(){
        if(!this.state.isDirty && this.state.audioPlayer != null){
            this.togglePlayer();
            return;
        }
        var tokenId = new Date().valueOf();
        this.setState({
            isProcessing: true,
            isDirty: false,
            tokenId: tokenId
        }, function(){
            var me = this;
            var voiceId = this.state.selectedVoice.id;
            var languageCode = this.state.selectedLanguage.languageCode;
            var text = this.state.text;
            const speechServiceProvider = this.props.user.getTextToSpeechProvider();
            var generateSpeechOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/convertToAudio"),
                parameterString: JSON.stringify({
                    text: TranslationApiHelper.getSSML(text, speechServiceProvider),
                    voiceId: voiceId,
                    languageCode: languageCode,
                    providerType: speechServiceProvider
                }),
                callback: function (data) {
                    if(tokenId != me.state.tokenId){
                        return;
                    }
                    if(me.state.audioPlayer){
                        me.state.audioPlayer.off();
                        me.state.audioPlayer.unload();
                    }
                    var blob = new Blob([data], {type: 'audio/mpeg'});
                    var url = URL.createObjectURL(blob);
                    var filename = generateSpeechOperation.getResponseHeader('Content-Disposition').match('.*filename=([^;]*)')[1];
                    var player = new Howl({
                        src: [url],
                        autoplay: true,
                        format: 'mp3'
                    });
                    player.once('play', function(){
                        me.setState({});
                    });
                    player.on('end', function(){
                        me.setState({});
                    });
                    me.setState({
                        isProcessing: false,
                        filename: filename,
                        audioBlob: blob,
                        audioPlayer: player,
                        audioLanguageCode: languageCode,
                        audioVoiceId: voiceId,
                        audioText: text
                    });
                }
            });
            generateSpeechOperation.submitRequest({responseType: 'arraybuffer'});
        });
    },

    saveAudio: function(){
        var fileBlob = this.state.audioBlob;
        var form = new File([fileBlob], this.state.filename);
        var me = this;
        this.setState({
            saving: true
        })
        var fileUploadOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
            headers:[{ name: "FlashCardActivityId", value: this.props.activityId }],
            fileObj: form,
            callback: function (uploadResponse) {
                var resultString = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var result = JSON.parse(JSON.parse(resultString));
                me.props.onSave(Utils.extend(result, {
                    filename: me.state.filename,
                    duration: me.state.audioPlayer.duration(),
                    text: me.state.audioText,
                    voiceId: me.state.audioVoiceId,
                    languageCode: me.state.audioLanguageCode
                }));
                me.persistUserLanguagePreference({
                    languageCode: me.state.audioLanguageCode,
                    voiceId: me.state.audioVoiceId
                });
                me.setState({
                    saving: false
                })
            }
        });
        fileUploadOperation.submitRequest();
    },

    togglePlayer: function(){
        var audioPlayer = this.state.audioPlayer;
        if(!audioPlayer){
            return;
        }
        if(audioPlayer.playing()){
            audioPlayer.pause();
        }else{
            audioPlayer.play();
        }
        this.setState({});
    },

    changeLanguage: function(selectedLanguage){
        this.state.audioPlayer && this.state.audioPlayer.pause();
        this.setState({
            selectedLanguage: selectedLanguage.language,
            selectedVoice: selectedLanguage.language.voices[0],
            text: this.state.isDefaultText ? this.getDefaultText(selectedLanguage.language.voices[0]) : this.state.text,
            isProcessing: false,
            tokenId: 0,
            isDirty: true
        })
    },

    getVoiceOptions: function(){
        var voices = this.state.selectedLanguage['voices'];
        var options = voices.map(function(voice){
            return {
                value: voice.id,
                label: '{0}, {1}'.format(voice['name'], voice['gender'])
            };
        });
        return <SkilltronUI.util.RadioGroup onChange={this.setVoice}
                                            value={this.state.selectedVoice['id']}
                                            options={options} />;
    },

    setVoice: function(option){
        var selectedVoice = this.state.selectedLanguage.voices.find(function(voice){
            return voice.id === option.value;
        });
        this.state.audioPlayer && this.state.audioPlayer.pause();
        this.setState({
            selectedVoice: selectedVoice,
            text: this.state.isDefaultText ? this.getDefaultText(selectedVoice) : this.state.text,
            isProcessing: false,
            tokenId: 0,
            isDirty: true
        })
    }
});
