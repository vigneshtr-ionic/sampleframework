Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

import TranslateOverwrittenPopup from "../../../../components/translation/TranslateOverwrittenPopup";
import LanguageSelector from "./LanguageSelector";
import AutoTranslateModal from "../../../../components/AutoTranslateModal";
import TranslationApiHelper from "../../../../helpers/TranslationApiHelper";
SkilltronUI.view.quiz.QuizView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        isNew: React.PropTypes.bool,
        user: React.PropTypes.object.isRequired,
        onDone: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        quizId: React.PropTypes.number,
        isPersonalized: React.PropTypes.bool,
        defaultToAnalyticsMode: React.PropTypes.bool,
        isLearner: React.PropTypes.bool,
        quizData: React.PropTypes.object,
        isFirstActivity: React.PropTypes.bool,
        onAnalyticsClose: React.PropTypes.func,
        moduleId: React.PropTypes.number.isRequired,
        activities: React.PropTypes.array,
        moduleType: React.PropTypes.number,
        moduleStatus: React.PropTypes.number,
        inValidateQuiz: React.PropTypes.func,
        showMandatoryActivityPopup: React.PropTypes.func,
        isValidQuizStructure: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onAnalyticsClose: Utils.emptyFn,
            quizData: null,
            isLearner: false,
            isFirstActivity: false,
            activities: [],
            moduleType: null,
            moduleStatus: null,
            inValidateQuiz: Utils.emptyFn,
            showMandatoryActivityPopup: Utils.emptyFn,
            isValidQuizStructure: true
        };
    },

    getInitialState: function () {
        return {
            exists: true,
            isNewQuiz: this.props.isNew === true,
            viewStatus: this.props.isNew ? Skilltron.ui.quiz.QuizViewStates.DRAFT : null,
            // viewStatus: Skilltron.ui.quiz.QuizViewStates.PUBLISHED, // FOR TESTING
            currentQuestionNumber: 1,
            quizQuestions: this.props.isNew ? [] : null,
            // quizQuestions: this.getMockQuestionsData(true), // FOR TESTING
            quizSettings: (this.props.quizData.metaInformation) ? new Skilltron.model.quiz.QuizSettings(JSON.parse(this.props.quizData.metaInformation)) : new Skilltron.model.quiz.QuizSettings(),
            isMandatory: this.props.quizData.isMandatory,
            isRevealed: !!this.props.quizData.isRevealed,
            isPersonalized: this.props.isPersonalized || false, // ONLY FOR EDU FLOW
            viewState: 1, // 1 .Build tab view, 2. Configure tab view, 3. Analytics tab view
            currentSectionName: S.getLocaleText("quizView.questionView.section1Label"),
            toDisplayNewSectionPopup: false,
            newSectionTitle: "",
            isPublished: false,
            isFullScreen: false,
            showDeleteConfirmation: false,
            needBreakDownReset: false,
            showLanguageSelector: false,
            showTranslatePopup: false,
            showOverwrittenPopup: false,
            showSaveConfirmation: false,
            selectedLanguages: [],
            translatedText: null,
            updatedFields: [],
            overWrittenFields:[],
            updatedTextFields: [],
            quizQuestionsMirror: [],
            version: new Date().valueOf(),
            translatedQuizIds: [],
            showDefaultLanguageSelector: false,
            isTranslationCompleted: false,
            fieldsMap: null,
            existingQuiz:{sectionLength:0,
                         answerExplanationLength:0},
            uploadingQuiz:{sectionLength:0,
                         answerExplanationLength:0}

        }
    },

    componentWillReceiveProps: function (nextProps) {
        if (nextProps.defaultToAnalyticsMode) {
            this.setState({
                viewState: 3
            })
        }
    },
    getMockQuestionsData: function (withData) {
        var qns = [], q;
        for (var i = 1; i <= 20; i++) {
            q = new Skilltron.model.quiz.QuizQuestion(new Heuristix.model.quiz.MultipleChoiceQuestion({
                question: new Heuristix.model.quiz.QuizQuestionContentItem({itemText: withData ? S.getLocaleText("quizView.questionView.questionLabel").format(i) : ""}),
                options: [
                    new Heuristix.model.quiz.QuizQuestionContentItem({itemText: withData ? S.getLocaleText("quizView.questionView.optionLabel").format(i, 1) : ""}),
                    new Heuristix.model.quiz.QuizQuestionContentItem({itemText: withData ? S.getLocaleText("quizView.questionView.optionLabel").format(i, 2) : ""}),
                    new Heuristix.model.quiz.QuizQuestionContentItem({itemText: withData ? S.getLocaleText("quizView.questionView.optionLabel").format(i, 3) : ""}),
                    new Heuristix.model.quiz.QuizQuestionContentItem({itemText: withData ? S.getLocaleText("quizView.questionView.optionLabel").format(i, 4) : ""})
                ]
            }));
            qns.push(q);
        }
        return qns;
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.unbind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.unbind("corporateflow:activityAnalyticsClicked", this.openAnalytics);
        Skilltron.app.AppHelper.unbind("corporateflow:quizSettingUpdate", this.setRevealedFromStorage);
        Skilltron.app.AppHelper.unbind("languageSelectionPopup:show", ()=> this.toggleLanguageSelectorPopup());
    },

    componentDidMount: function () {
        // Event to handle close button in Creation
        Skilltron.app.AppHelper.bind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.bind("corporateflow:activityAnalyticsClicked", this.openAnalytics);
        Skilltron.app.AppHelper.bind("corporateflow:quizSettingUpdate", this.setRevealedFromStorage);
        Skilltron.app.AppHelper.bind("languageSelectionPopup:show", ()=> this.toggleLanguageSelectorPopup());
        const me = this;
        const callBack = ()=> {
            if(me.props.user.isAutoTranslateForContentEnabled()){
                const translatedQuizIds = me.props.activities
                        .filter(({activityId, groupId, volume})=> groupId === me.props.quizData.groupId 
                                                                    && activityId != me.props.quizId 
                                                                    && volume != 0)
                        .map(({activityId})=> activityId);
                new Promise(resolve=>{
                    const defaultLanguage = me.state.quizSettings.getDefaultQuizLanguage();
                    if(defaultLanguage === "" && translatedQuizIds.length > 0){
                        Skilltron.ui.quiz.QuizDataHelper.retrieveQuiz(translatedQuizIds[0], me.props.user.userName,resolve);
                    }
                    else if(defaultLanguage === "" && translatedQuizIds.length === 0){
                        me.state.quizSettings.setDefaultQuizLanguage(me.props.quizData.contentLanguage)
                        resolve();
                    }
                    else{
                        resolve();
                    }
                }).then((quizData)=>{
                    const quizSettings = quizData? quizData.quizSettings : me.state.quizSettings;
                    me.setState({
                        translatedQuizIds:translatedQuizIds,
                        quizQuestionsMirror: Skilltron.ui.quiz.QuizTranslationHelper.getQuizTextFields(me.state.quizQuestions,true),
                        quizSettings: quizSettings,
                    });
                })
            }
            var editable = this.state.viewStatus === Skilltron.ui.quiz.QuizViewStates.DRAFT &&
                this.props.user.canEditActivity({ isPersonalized: this.state.isPersonalized }, this.props?.moduleType);
            this.updateQuizData(editable)
        };
        if (this.props.isNew) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            },callBack);
            return;
        }
        Skilltron.ui.quiz.QuizDataHelper.retrieveQuiz(this.props.quizId, this.props.user.userName, function (quizViewData) {
            var sectionListing = quizViewData.quizQuestions.groupBy(function (questionItem) {
                return questionItem.sectionName;
            });
            var firstSectionLabel = S.getLocaleText("quizView.questionView.section1Label");
            if (sectionListing.length > 0) {
                firstSectionLabel = JSON.parse(sectionListing[0].key);
            }

            var quizState = Utils.extend({
                loadingState: quizViewData.quizQuestions.length === 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                viewState: (me.props.defaultToAnalyticsMode) ? 3 : me.state.viewState,
                currentSectionName: firstSectionLabel,
                isMandatory: quizViewData.isMandatory,
                isPublished: quizViewData.isPublished,
                isRevealed: quizViewData.isRevealed,
                isPersonalized:quizViewData.isPersonalized,
            }, quizViewData);
            me.setState(quizState,callBack);
        });
    },

    areAllQuestionsValid: function () {
        var isValid = true;
        for (var i = 0; i < this.state.quizQuestions.length; i++) {
            isValid = isValid && this.state.quizQuestions[i].isValid(true);
            if (!isValid) {
                break;
            }
        }
        return isValid;
    },

    toggleFullScreen: function () {
        var isFullScreen = !this.state.isFullScreen;
        this.setState({
            isFullScreen: isFullScreen
        })
    },

    openSettings: function () {
        this.setState({
            viewState: 2
        });
    },

    openAnalytics: function () {
        this.setState({
            viewState: 3
        });
    },

    hideSettings: function () {
        this.setState({
            viewState: 1
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivitySettingClose", this);
        });
    },

    hideAnalytics: function () {
        this.setState({
            viewState: 1
        },function () {
            this.props.onAnalyticsClose();
        });
    },

    getDataToCheck: function () {
        return this.state.quizQuestions;
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
            S.getLocaleText("quizView.questionView.fetchingMessage"), true);
    },

    showEmptyData: function () {
        var me = this, defaultSectionName = S.getLocaleText("quizView.questionView.section1Label");
        var contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(function (language) {
            return language.lang === this.props.quizData.contentLanguage;
        }, this);
        var selectionMessage = contentLanguage && this.props.user.isMultiContentLanguageEnabled() ? S.getLocaleText("quizView.questionView.languagenotelabel").format(contentLanguage.display) : S.getLocaleText("quizView.questionView.heading");
        let onManualAddition = ()=> me.addNewQuestion(defaultSectionName);
        const isGroupActivity = me.props.activities.some(a=> a.groupId === me.props.quizData.groupId 
                                                    && a.activityId != me.props.quizId 
                                                    && a.volume != 0)
        if(this.props.user.isMultiContentLanguageEnabled() && me.props.user.isAutoTranslateForContentEnabled() && isGroupActivity){
            onManualAddition = () => Skilltron.ui.quiz.QuizTranslationHelper.createEmptyQuizForMulitilingual(me.props, me.updateState, onManualAddition);
        }
        const emptyContent = (!this.state.exists) ?
            this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
                S.getLocaleText("quizView.questionView.emptyMessage")) :
            <SkilltronUI.view.quiz.QuizCreationSplashView onManualAddition={onManualAddition}
                                                          onClosePanel={this.props.onCancel}
                                                          isFirstActivity={this.props.isFirstActivity}
                                                          manualAddLabel={selectionMessage}
                                                          isCloseBtnNeeded={true}
                                                          user={this.props.user}
                                                          quizId={this.props.quizData.quizId}
                                                          quizExcelImportQuestions={this.quizExcelImportQuestions}/>;

        return emptyContent;
    },

    checkAndRenderDeleteConfirmation: function () {
        var deleteConfirmation = "";
        if (this.state.showDeleteConfirmation) {
            var contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(function (language) {
                return language.lang === this.props.quizData.contentLanguage;
            }, this);
            var deleteConfirmationMessage = contentLanguage && this.props.user.isMultiContentLanguageEnabled() ? S.getLocaleText("quizView.questionView.deleteLangQuiz").format(contentLanguage.display) : S.getLocaleText("quizView.questionView.deletequiz");
            deleteConfirmation = (
                <SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert onSubmit={this.deleteQuiz}
                                                                     messageText={deleteConfirmationMessage}
                                                                     onCancel={this.cancelDelete}
                                                                     noButtonText={S.getLocaleText("common.cancelButton")}
                                                                     yesButtonText={S.getLocaleText("common.okayButton")}
                    />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return deleteConfirmation;
    },

    showDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: true
        });
    },

    cancelDelete: function () {
        this.setState({
            showDeleteConfirmation: false
        });
    },

    deleteQuiz() {
        var me = this;
        this.setState({
            showDeleteConfirmation: false
        }, ()=> {
            if(this.state.quizSettings.getDefaultQuizLanguage() === this.props.quizData.contentLanguage && this.state.translatedQuizIds.length > 0){
                this.toggleDefaultLanguageSelector();
            }else{
                Skilltron.app.AppHelper.fire("corporateflow:onActivityDelete", me);
            }
        });
    },

    showData: function () {
        return (
            <div className={(this.props.ctrCls + ' tabbar-redesigned') || "row v-span-viewport-below-top-bar"}>
                {this.renderQuestionDetailView()}
                {this.renderQuizSettingsPopup()}
                {this.renderQuizAnalyticsPopUp()}
                {this.checkAndRenderDeleteConfirmation()}
                {this.state.showLanguageSelector && this.renderLanguageSelectorPopup()}
                {this.state.showTranslatePopup && this.renderTranslatePopup()}
                {this.state.showOverwrittenPopup && this.renderOverwrittenPopup()}
                {this.state.showSaveConfirmation && this.renderSaveConfirmation()}
                {this.state.showDefaultLanguageSelector && this.renderDefaultLanguageSelector()}
            </div>);
    },

    toggleLanguageSelectorPopup(save = false){
        this.setState({
            showLanguageSelector: !this.state.showLanguageSelector,
            ...(save ? {showTranslatePopup : true} : {selectedLanguages : []})
        })
    },

    toggleTranslatePopup(){
        this.setState({
            showTranslatePopup: !this.state.showTranslatePopup,
            ...(this.state.showTranslatePopup ? {translatedText: null} : {})
        })
    },

    toggleOverwrittenPopup(reset= false){
        this.setState({
            showOverwrittenPopup: !this.state.showOverwrittenPopup,
            ...(reset?{
                selectedLanguages: [],
                translatedText: null,
                updatedFields:[],
                updatedTextFields: [],
            }
            :{})
        })
    },

    toggleDefaultLanguageSelector(setAsDefaultLanguage){
        this.setState({
            showDefaultLanguageSelector: !this.state.showDefaultLanguageSelector,
            ...(!setAsDefaultLanguage ? 
                        {selectedLanguages: []}
                        :{}
                )
        },()=>{
            if(setAsDefaultLanguage && this.state.selectedLanguages.length > 0){
                Skilltron.ui.quiz.QuizTranslationHelper.updateDefaultLangugeForTranslatedQuizzes(this.state.selectedLanguages[0], this.props.user, this.state.translatedQuizIds,()=>{
                    Skilltron.app.AppHelper.fire("corporateflow:onActivityDelete")
                })
            }
        })
    },

    onTranslationComplete(translatedText){
        this.setState({
            isTranslationCompleted: true,
            translatedText: translatedText,
        })
    },

    checkAndTranslate(translatedText = null){
        let overwritePromiseList = [];
        let selectedLanguages = [...this.state.selectedLanguages]; 
        const lang = this.props.quizData.contentLanguage;
        const fieldsMap = this.state.fieldsMap;
        translatedText = this.state.translatedText || translatedText;
        if(fieldsMap){
            selectedLanguages.push(lang);
            if(translatedText){
                translatedText[lang] = Object.keys(translatedText[selectedLanguages[0]])
                                                .reduce((pre, cur)=>(pre[cur] = cur, pre),{});
            }
        }
        selectedLanguages.forEach(language => {
            const activityIndex = this.props.activities.findIndex(item => item.groupId == this.props.quizData.groupId 
                                                                            && item.contentLanguage == language);
            if(activityIndex !== -1 && this.props.activities[activityIndex].volume !== 0){   // Check For Overwrite
                let apiCall = new Promise((resolve) => 
                    Skilltron.ui.quiz.QuizDataHelper.retrieveQuiz(this.props.activities[activityIndex].activityId, this.props.user.userName,resolve,language)
                );
                overwritePromiseList.push(apiCall);
            }
        });
        Promise.all(overwritePromiseList).then((Quizzes) => {
            if(fieldsMap){
                Quizzes = Skilltron.ui.quiz.QuizTranslationHelper.updateEditedChanges(Quizzes, this.state.quizQuestions, this.state.fieldsMap, translatedText, this.props.user)
            }
            const group = this.props.activities.filter(item => item.groupId == this.props.quizData.groupId).map(a => a.contentLanguage);
            const newTranslation = selectedLanguages.some(lang=> !group.includes(lang));
            if(translatedText){
                const fields= Skilltron.ui.quiz.QuizTranslationHelper.findUpdatedAndOverWrittenFields(Quizzes, this.state.quizQuestions, this.state.updatedTextFields, translatedText);
                const updatedFields = fields.updatedFields,overWrittenFields = fields.overWrittenFields;
                if(updatedFields.length > 0){
                    // If user performed any update in existing fields
                    this.setState({
                        updatedFields : updatedFields,
                        overWrittenFields : overWrittenFields,
                        translatedText: translatedText,
                        showTranslatePopup: false,
                        ...(overWrittenFields.length > 0 ? {showOverwrittenPopup : true} : {})
                    },() =>{
                        if(overWrittenFields.length === 0){
                            this.onOverwriteComplete();
                        }
                    });
                }else{
                    // If user perform move and add
                    this.setState({
                        showTranslatePopup: false,
                        translatedText: translatedText,
                    },()=> this.onOverwriteComplete())
                    
                }
            }else{
                // If user perform only move action
                this.onOverwriteComplete();
            }
        });
    },

    onLanguageSelect(lang){
        let selectedLanguages =[...this.state.selectedLanguages] ,index = selectedLanguages.indexOf(lang);
        this.setState({
            selectedLanguages: selectedLanguages.splice(index, ...(index === -1  ? [0,lang] : [1] )) && selectedLanguages
        })
    },

    onDefaultLanguageSelect(lang){
        this.setState({
            selectedLanguages: [lang]
        })
    },

    findFieldAndToggle(currentField, fieldIndex){
        const fields = currentField.fields.map((field,index)=>{
            if(fieldIndex === index) //find Field
                return {
                    ...field,
                    approve: !field.approve
                };
            return field;
        })
        return {
            ...currentField,
            fields
        };
    },

    onFieldToggle(mainIndex, fieldIndex){
        const overWrittenFields = this.state.overWrittenFields.map((field,index)=>{
            if(mainIndex === index){  //find Languange
                return this.findFieldAndToggle(field,fieldIndex)
            }
            return field;
        });
        this.setState({
            overWrittenFields
        })
    },

    onLanguageToggle(activeIndex){
        const overWrittenFields = this.state.overWrittenFields.map((item,index)=>{
            if(activeIndex === index){
                const approve = item.fields.some(field => field.approve === false);
                const fields = item.fields.map(field=>({
                    ...field,
                    approve
                }));
                return {
                    ...item,
                    fields
                };
            }
            return item;
        });
        this.setState({
            overWrittenFields
        })
    },

    onOverwriteComplete: function(overwrite = false){
        if(this.state.showOverwrittenPopup){
            this.toggleOverwrittenPopup();
        }
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.overwriteInProgress")});
        this.updateVersion();
        new Promise(resolve => {
            if(this.state.updatedFields.length >0 ){
                let updatedFields = this.state.updatedFields;
                if(overwrite){
                    this.state.overWrittenFields.forEach((item) =>{
                        item.fields.forEach((field, i)=>{
                            if(field.approve){
                                updatedFields[item.indexMap].fields[item.fieldIndexMap[i]].approve = true;
                            }
                        })
                    })
                }
                Skilltron.ui.quiz.QuizTranslationHelper.onQuestionOverwritten(updatedFields, this.props.user, resolve);
            }
            else{
                resolve();
            }
        }).then(() => {
            Skilltron.ui.quiz.QuizTranslationHelper.translateQuiz(this.state.selectedLanguages, this.saveQuiz, this.updateState, this.props, this.state.quizQuestions, this.state.translatedQuizIds);
        })
    },

    renderTranslatePopup(){
        let contentForTranslate = this.state.updatedTextFields.map(({value})=> value);
        if(contentForTranslate.length === 0){
            contentForTranslate = Skilltron.ui.quiz.QuizTranslationHelper.getTextListForTranslation(this.state.quizQuestions);
        }
        const targetLanguages= this.state.selectedLanguages.map(lang => TranslationApiHelper.getTranslationLanguageCode(lang));
        const srcLanguage = TranslationApiHelper.getTranslationLanguageCode(this.props.quizData.contentLanguage);
        const isOverwrite = this.props.activities.some(item => item.groupId == this.props.quizData.groupId 
                                                && item.volume  !== 0
                                                && this.state.selectedLanguages.includes(item.contentLanguage));
        const header = () => (<div className="progress-popup-header">
                                <p>{S.getLocaleText("flashCardView.addLanguage")}</p>
                            </div>);
        return(<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
            <AutoTranslateModal modalTitle={S.getLocaleText("flashCardView.addLanguage")}
                contentText={S.getLocaleText("flashCardView.tranlationInProgress")}
                sourceLanguage={srcLanguage}
                targetLanguages={targetLanguages}
                contentForTranslate={contentForTranslate}
                onTranslationComplete={isOverwrite ? this.checkAndTranslate : this.onTranslationComplete }
                onOkButtonClick={()=> this.checkAndTranslate()}
                onCloseButtonClick={this.toggleTranslatePopup}
                hideOkButton={!this.state.isTranslationCompleted || isOverwrite}
                hideCancelButton={this.state.isTranslationCompleted && !isOverwrite}
                hideCompletion={isOverwrite}
                header={header}/>
        </SkilltronUI.util.LocalizedOverlay>)
    },

    renderLanguageSelectorPopup(){
        let contentLanguages = this.props.user.getAllowedContentLanguages();
        let languages = Skilltron.app.AppHelper.getLanguageOptions().filter(({lang})=>contentLanguages.includes(lang)).filter(({lang})=>this.props.quizData.contentLanguage !== lang);
        
        return(<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
            <LanguageSelector modalTitle={S.getLocaleText("flashCardView.addLanguage")}
                okButtonLabel={S.getLocaleText("flashCardView.translate")}
                hideCancelButton={true}
                okButtonCls={this.state.selectedLanguages.length > 0 ? "":"btn-disabled"}
                onCloseButtonClick={()=>this.toggleLanguageSelectorPopup()} 
                onOkButtonClick={()=>this.toggleLanguageSelectorPopup(true)}
                selectedLanguages={this.state.selectedLanguages}
                onLanguageSelect={this.onLanguageSelect}
                languages={languages}/>
        </SkilltronUI.util.LocalizedOverlay>)
    },

    renderOverwrittenPopup(){
        const isDefaultLanguageChange = this.state.overWrittenFields.some(({lang})=>lang === this.state.quizSettings.getDefaultQuizLanguage());
        const isApproved = this.state.overWrittenFields.some(({fields})=>fields.some(({approve})=>approve));
        return(<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
            <TranslateOverwrittenPopup modalTitle={S.getLocaleText("quizView.overwriteTitle")}
                alertMessage={isDefaultLanguageChange ? S.getLocaleText("quizView.overwriteAlert") : null}
                fields={this.state.overWrittenFields}
                onHeaderToggle={this.onLanguageToggle}
                onFieldToggle={this.onFieldToggle}
                closeButtonLabel={S.getLocaleText("quizView.ignore")}
                okButtonLabel={S.getLocaleText("quizView.overwrite")}
                closeButtonCls="secondary-button"
                okButtonCls={isApproved?"":"btn-disabled"}
                onCloseButtonClick={()=> this.onOverwriteComplete()}
                onOkButtonClick={()=> this.onOverwriteComplete(true)}
                onModalClose={()=>this.toggleOverwrittenPopup(true)}
                />
        </SkilltronUI.util.LocalizedOverlay>)
    },

    renderDefaultLanguageSelector(){
        const contentLanguages = this.props.activities.filter(({activityId})=> this.state.translatedQuizIds.includes(activityId)).map(({contentLanguage})=>contentLanguage);
        const languages =  Skilltron.app.AppHelper.getLanguageOptions().filter(({lang})=>contentLanguages.includes(lang));
        
        return(<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
            <LanguageSelector modalTitle={S.getLocaleText("quizView.selectDefaultMessage")}
                okButtonLabel={S.getLocaleText("common.proceed")}
                okButtonCls={this.state.selectedLanguages.length > 0 ? "":"btn-disabled"}
                closeButtonCls ={"secondary-button"}
                onCloseButtonClick={()=>this.toggleDefaultLanguageSelector()} 
                onOkButtonClick={()=>this.toggleDefaultLanguageSelector(true)}
                selectedLanguages={this.state.selectedLanguages}
                onLanguageSelect={this.onDefaultLanguageSelect}
                languages={languages}
                header={()=> Skilltron.ui.quiz.QuizTranslationHelper.defaultLanguageSelectorHeader(S.getLocaleText("quizView.selectDefaultMessage"), S.getLocaleText("quizView.deletionAlert"), ()=>this.toggleDefaultLanguageSelector())}
                />
        </SkilltronUI.util.LocalizedOverlay>)
    },

    updateVersion(){
        let quizQuestions = this.state.quizQuestions;
        this.state.updatedTextFields.forEach(field=>{
            let currectEdit = quizQuestions[field.questionNo - 1].quizQuestionMetadata.edit;
            switch(field.updateType){
                case Skilltron.ui.quiz.QuizTranslationHelper.UPDATE_TYPE.QUESTION:
                    currectEdit.question = field.newVersion;
                    break;
                case Skilltron.ui.quiz.QuizTranslationHelper.UPDATE_TYPE.OPTION:
                    currectEdit.options[field.optionNo - 1] = field.newVersion;
                    break;
                case Skilltron.ui.quiz.QuizTranslationHelper.UPDATE_TYPE.EXPLANATION:
                    currectEdit.questionExplanation = field.newVersion;
                    break;
                case Skilltron.ui.quiz.QuizTranslationHelper.UPDATE_TYPE.SECTION_NAME:
                    currectEdit.sectionName = field.newVersion;
                    break;
            }
        });
        return quizQuestions;
    },

    renderSaveConfirmation: function (){
        const me = this;
        const newVersion = this.state.updatedTextFields.length > 0? this.state.updatedTextFields[0].newVersion  : this.state.version;
        const onCancel = () =>{
            me.updateVersion();
            me.setState({
                showSaveConfirmation: false,
                version: new Date().valueOf(),
                updatedTextFields: [],
                quizQuestionsMirror: Skilltron.ui.quiz.QuizTranslationHelper.getQuizTextFields(this.state.quizQuestions, true)
            },() => me.saveQuiz(_,_,false,_,false))
        }
        const onProceed = () =>{
            me.setState({
                version: newVersion,
                showSaveConfirmation: false
            },() => me.saveQuiz(_,_,false,_,true))
        }
        const onClose = () =>{
            me.setState({
                showSaveConfirmation : false,
                updatedTextFields: []
            })
        }
        return <div className={"activity-setting-overlay document-setting setting-overlay confirm-setting"}>
        <div className={"col-xs-4 advance-setting-alert user-alert activity-settings-container"}>
            <div className={"popup-heading"}>
                <AppButton buttonCls="close-alert-button" buttonIconCls="icon-close-delete"
                    clickHandler={onClose}/>
                <div className={"heading-text"}>
                    {S.getLocaleText("common.confirmButton")}
                </div>
            </div>
            <div className={"setting-container"}>
                <div className="input-with-units">
                {S.getLocaleText("quizView.saveConfirmation")}
                </div>
                <div className="input-with-units">
                {S.getLocaleText("quizView.confirmationProceed")}
                </div>
            </div>
            <div className={"button-container"}>
                <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                           clickHandler={onCancel}/>
                <AppButton buttonCls={"close-icon"} buttonLabel={"common.proceed"}
                           clickHandler={onProceed}/>
            </div>
        </div>
    </div>;
    },

    renderQuestionDetailView: function () {
        var currentSectionQuestionCollection = this.state.quizQuestions.filter(function (questionItem) {
            return (questionItem.sectionName === this.state.currentSectionName);
        }, this);

        var sectionListing = this.state.quizQuestions.groupBy(function (questionItem) {
            return questionItem.sectionName;
        });

        var firstSectionName = JSON.parse(sectionListing[0].key);
        var lastSectionName = JSON.parse(sectionListing[sectionListing.length - 1].key);

        var questionToRender = currentSectionQuestionCollection[this.state.currentQuestionNumber - 1];
        if (!questionToRender) {
            throw S.getLocaleText("quizView.questionView.invalidQuestionForCurrentQNo").format(this.state.currentQuestionNumber);
        }
        var uniqueKey = "question-detailed-view-{0}-{1}".format(this.state.currentQuestionNumber,
            questionToRender.getQuestionId());
        var isDraft = this.state.viewStatus === Skilltron.ui.quiz.QuizViewStates.DRAFT &&
            this.props.user.canEditActivity({isPersonalized: this.state.isPersonalized}, this.props?.moduleType);
        const multiLangEnabled = this.props.user.isMultiContentLanguageEnabled();
        const isAutoTranslationEnabled = this.props.user.isAutoTranslateForContentEnabled();
        let isEditable = isDraft && !multiLangEnabled, editableSectionName = isDraft && !multiLangEnabled;
        return (
            <div className="quiz-content-container">
                {this.displaySectionInput()}
                {<SkilltronUI.view.quiz.SectionListing
                    ctrCls="hidden-xs hidden-sm col-md-4 col-lg-3"
                    ref="sectionCollection"
                    questions={this.state.quizQuestions}
                    onAddNewSection={this.displayNewSectionPopup}
                    onAddNewQuestion={this.addNewQuestion}
                    onQuestionSelection={this.switchToQuestion}
                    currentQuestionNumber={this.state.currentQuestionNumber}
                    currentSectionName={this.state.currentSectionName}
                    onDeleteQuestion={this.onQuestionDelete}
                    onDeleteSection={this.onSectionDelete}
                    onResetSectionName={this.changeSectionNameForQuestions}
                    onQuestionMoveDown={this.moveQuestionDown}
                    onQuestionMoveUp={this.moveQuestionUp}
                    onResetSectionNameForQuestion={this.changeSectionNameForQuestion}
                    editable={isEditable}
                    exportable={this.state.quizQuestions.length !== 0 && !this.props.isNew}
                    onExport={this.exportToExcel}
                    editableSectionName={editableSectionName}/>}

                <SkilltronUI.view.quiz.QuizQuestionDetailedView
                    key={uniqueKey}
                    ctrCls="col-xs-12 col-md-8 col-lg-9"
                    editable={isEditable}
                    questions={this.state.quizQuestions}
                    onDelete={this.showDeleteConfirmation}
                    questionToRender={questionToRender}
                    currentQuestionNumber={this.state.currentQuestionNumber}
                    currentSectionName={this.state.currentSectionName}
                    firstSectionName={firstSectionName}
                    lastSectionName={lastSectionName}
                    onSave={this.checkSectionUpdates}
                    onDone={this.onDone}
                    gotoPreviousQuestion={this.gotoPreviousQuestion}
                    gotoNextQuestion={this.gotoNextQuestion}
                    onQuestionUpdate={this.fireQuestionChanges}
                    user={this.props.user}
                    inValidateQuiz={this.props.inValidateQuiz}
                    //isMandatory={this.state.isMandatory}
                    //isRevealed={this.state.isRevealed}
                    isLearner={this.props.isLearner}
                    isNewQuiz={this.props.isNew}
                    moduleStatus={this.props.moduleStatus}
                    quizId={this.props.quizId}/>
            </div>);
    },

    onSectionDelete: function(sectionName)
    {
        var me = this;
        var quizSetting = this.state.quizSettings;
        var needBreakDownReset = false;
        if (!quizSetting.selectAllQuestions) {
            needBreakDownReset = this.isQuestionAllocationResetNeeded(sectionName);
        }
        if (needBreakDownReset) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            yesButtonText={S.getLocaleText("common.delete")}
                            noButtonText={S.getLocaleText("common.cancelButton")}
                            onSubmit={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                                me.deleteSection(sectionName);
                            }}
                            onCancel={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}
                            messageText={S.getLocaleText("quizView.questionView.sectionDeletetionWarning")}
                        />
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        } else {
            me.deleteSection(sectionName);
        }
    },

    renderQuizSettingsPopup: function () {
        var popUpContent = "";
        if (this.state.viewState === 2) {
            var isDraft = this.state.viewStatus === Skilltron.ui.quiz.QuizViewStates.DRAFT &&
                this.props.user.canEditActivity({isPersonalized: this.state.isPersonalized}, this.props?.moduleType);
            popUpContent = <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay quiz-overlay {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("common.settings")}
                        </div>
                        <div className={"btn-container"}>
                            <AppButton
                                buttonCls={"toggle-fullscreen-btn"}
                                buttonIconCls={this.state.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                                clickHandler={this.toggleFullScreen}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <SkilltronUI.view.quiz.QuizSettingsDisplay ctrCls="quiz-content-container"
                                                                   user={this.props.user}
                                                                   saveOnOpen={this.state.needBreakDownReset}
                                                                   quizSettings={this.state.quizSettings}
                                                                   quizId={this.props.quizId}
                                                                   isMandatory={this.state.isMandatory}
                                                                   isRevealed={this.state.isRevealed}
                                                                   toAllowSettingsChange={isDraft && !this.props.quizData.isConsumed}
                                                                   editable={true}
                                                                   onRevealedStatusChange={this.setRevealedStatus}
                                                                   questions={this.state.quizQuestions}
                                                                   onSave={this.updateQuizSettingsOnSave}
                                                                   onCancel={this.hideSettings}
                                                                   onDone={this.updateQuizSettings}
                                                                   showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}
                        />
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>;
        }
        return popUpContent;
    },

    renderQuizAnalyticsPopUp: function () {
        var popUpContent = "";
        if (this.state.viewState === 3) {
            popUpContent = <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay quiz-overlay {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("common.analytics")}
                        </div>
                        <div className={"btn-container"}>
                            <AppButton
                                buttonCls={"toggle-fullscreen-btn"}
                                buttonIconCls={this.state.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                                clickHandler={this.toggleFullScreen}/>
                            <AppButton
                                buttonCls={"close-btn"}
                                buttonIconCls={"corp-close-icon"}
                                isNewIcon={true}
                                clickHandler={this.hideAnalytics}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <SkilltronUI.view.quiz.QuizAnalyticsView ctrCls="quiz-content-container"
                                                                 onBack={this.props.onCancel}
                                                                 quizSettings={this.state.quizSettings}
                                                                 quizQuestions={this.state.quizQuestions}
                                                                 quizId={this.props.quizId} user={this.props.user}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>;
        }
        return popUpContent;
    },

    canProceedClosing: function () {
        return !this.state.needBreakDownReset;
    },

    checkSectionUpdates: function(e,onSaveComplete)
    {
        var me = this;
        var quizSetting = this.state.quizSettings;
        if (this.state.needBreakDownReset) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            yesButtonText={S.getLocaleText("common.saveButton")}
                            noButtonText={S.getLocaleText("common.cancelButton")}
                            onSubmit={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                                quizSetting.resetQuestionBreakDown();
                                quizSetting.selectedQuestionCollection = [];
                                quizSetting.selectAllQuestions = true;
                                me.setState({
                                    quizSettings: quizSetting,
                                    needBreakDownReset: true
                                }, function () {
                                    this.openSettings(false);
                                    me.saveQuiz(e, onSaveComplete);
                                });
                            }}
                            onCancel={function () {
                                me.hideSettings();
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}
                            messageText={S.getLocaleText("quizView.questionView.sectionQuestionDeletetionWarning")}
                        />
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        } else {
            this.saveQuiz(e, onSaveComplete);
        }
    },

    quizSaveForMultilingual: function (proceedToSave, fieldsMap, fields, resolve){
        const newVersion = new Date().valueOf(), me=this;
        let updatedTextFields = this.state.updatedTextFields.concat(fields);
        if(this.state.selectedLanguages.length > 0 ){
            return resolve();
        }
        if(!proceedToSave){
            const currentQuiz = Skilltron.ui.quiz.QuizTranslationHelper.getQuizTextFields(this.state.quizQuestions);
            updatedTextFields.concat(Skilltron.ui.quiz.QuizTranslationHelper.findUpdatedFields(this.state.quizQuestionsMirror,currentQuiz,this.state.quizQuestions,newVersion));
        }
        const availableLangs = this.props.activities.filter(({activityId}) => this.state.translatedQuizIds.includes(activityId))
                                    .map(({contentLanguage})=>contentLanguage);
        const isDefaultLanguageChange = this.state.quizSettings.getDefaultQuizLanguage() == this.props.quizData.contentLanguage;
        if(isDefaultLanguageChange && updatedTextFields.length > 0 ){
            if(proceedToSave){
                this.setState({
                    selectedLanguages : availableLangs,
                    showTranslatePopup : true,
                    updatedTextFields: updatedTextFields
                }, ()=> Skilltron.app.AppHelper.hideLoadingMask())
            }
            else{
                this.setState({
                    showSaveConfirmation: true,
                    updatedTextFields : updatedTextFields,
                    fieldsMap: fieldsMap,
                }, ()=> Skilltron.app.AppHelper.hideLoadingMask())
            }
        }
        else if(isDefaultLanguageChange && availableLangs.length > 0 && fieldsMap){
            this.setState({
                updatedTextFields : updatedTextFields,
                fieldsMap: fieldsMap,
                selectedLanguages: availableLangs
            }, ()=> me.checkAndTranslate())
        }
        else if(!isDefaultLanguageChange || (isDefaultLanguageChange && availableLangs.length > 0)){
            me.setState({
                updatedTextFields: updatedTextFields,
                fieldsMap: fieldsMap,
            }, ()=> {
                if(!isDefaultLanguageChange){
                    me.updateVersion();
                }
                resolve();
            });
        }
        else{
            resolve();
        }
    },

    
    // Functions that will handle navigational flow
    saveQuiz: function (event, onSaveComplete, isTranslate = false, newQuiz, proceedToSave = false) {
        let me = this,data = Utils.extend({user: this.props.user, isQuizValid: this.isQuizValid()}, this.state), fieldsMap = false,fields= [];
        const autoTranslationEnabled = this.props.user.isAutoTranslateForContentEnabled();
        data.quizQuestions.forEach(question=> {
            let quizQuestionMetadata = question.getQuizQuestionMetadata();
            if(!quizQuestionMetadata?.edit){
                let edit = Skilltron.ui.quiz.QuizTranslationHelper.getDefaultQuizQuestionEditObj(question.getOptionCount(),this.state.version);
                quizQuestionMetadata ? quizQuestionMetadata.edit = edit : question.setQuizQuestionMetadata({edit : edit});
            }
        });
        if(!this.state.isNewQuiz && !proceedToSave && (!isTranslate || !autoTranslationEnabled)){
            [fieldsMap,fields] = Skilltron.ui.quiz.QuizTranslationHelper.findEditedQuizFields(this.state.quizQuestions, this.state.quizQuestionsMirror, this.state.version);
        }
        onSaveComplete = onSaveComplete ? onSaveComplete : () => Skilltron.app.AppHelper.hideLoadingMask();

        data.isMandatory = this.state.isMandatory;
        data.isPublished = this.state.isPublished;
        this.state.quizQuestions.forEach((questionItem, i)=> questionItem.setQuestionNo(i + 1));

        if (data.quizSettings.selectedQuestionCollection.length > 0) {
            var quizIds = data.quizQuestions.map((item) =>item.questionId);
            var isAllIdsPresent = true;
            data.quizSettings.selectedQuestionCollection.forEach((item)=>{
                if (!quizIds.contains(item)) {
                    isAllIdsPresent = false;
                }
            });
            if (!isAllIdsPresent) {
                data.quizSettings.selectedQuestionCollection = this.getSelectedQuestionIds(data);
            }
        }
        
        let quizId = isTranslate? newQuiz.activityId : this.props.quizId;
        let callBackFunction = onSaveComplete, newData = null;
        const isDefaultLanguageChange = me.state.quizSettings.getDefaultQuizLanguage() == me.props.quizData.contentLanguage;
        let defaultCallback = () =>{
            Skilltron.app.AppHelper.hideLoadingMask();
            var editable = this.state.viewStatus === Skilltron.ui.quiz.QuizViewStates.DRAFT &&
                this.props.user.canEditActivity({ isPersonalized: this.state.isPersonalized }, this.props?.moduleType);
            me.updateQuizData(editable);
            if (me.state.isNewQuiz === true) {
                me.setState({
                    quizQuestionsMirror: Skilltron.ui.quiz.QuizTranslationHelper.getQuizTextFields(me.state.quizQuestions, true),
                    updatedTextFields: [],
                    isNewQuiz: false,
                    version: new Date().valueOf()
                }, () =>{
                    onSaveComplete();
                });
            }else if(!isDefaultLanguageChange){
                me.setState({
                    quizQuestionsMirror: Skilltron.ui.quiz.QuizTranslationHelper.getQuizTextFields(me.state.quizQuestions, true),
                    updatedTextFields: [],
                    version: new Date().valueOf()
                }, () =>{
                    onSaveComplete();
                });
            }
            else {
                onSaveComplete();
            }
        };
        let availableLangs = this.props.activities
                                .filter(({groupId, contentLanguage}) => groupId === this.props.quizData.groupId && contentLanguage != this.props.quizData.contentLanguage)
                                .map(({contentLanguage})=>contentLanguage);
        new Promise((resolve)=>{
            if(this.state.isNewQuiz || (!isTranslate && availableLangs.length === 0) || (!autoTranslationEnabled)){ 
                // If quiz is new or not a multilingual
                callBackFunction = defaultCallback;
                resolve();
            }
            else if (isTranslate){ 
                // If its a translation
                newData = Skilltron.ui.quiz.QuizTranslationHelper.createQuizForTranslate(data,this.state.translatedText[newQuiz.contentLanguage]);
                newData.quizSettings.getDefaultQuizLanguage() == "" && newData.quizSettings.setDefaultQuizLanguage(this.state.quizSettings.getDefaultQuizLanguage());
                resolve();
            }
            else{
                // If quiz is multilingual
                callBackFunction = defaultCallback;
                this.quizSaveForMultilingual(proceedToSave, fieldsMap, fields, resolve);
            }
        }).then(()=>{
            var isValidQuiz = Skilltron.ui.quiz.QuizDataHelper.toValidateQuiz(this.props.moduleStatus,this.props.isValidQuizStructure);
            const saveQuiz = Skilltron.ui.quiz.QuizDataHelper.saveQuiz;

            if (isValidQuiz) {
              Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.saveQuizInProgress")});
              saveQuiz(quizId, isTranslate ? newData : data, callBackFunction);
            } else {
              Skilltron.app.AppHelper.hideLoadingMask();
              this.props.onCancel();
            }
        })

    },

    updateQuizSettings: function (newQuizSettings) {
        this.setState({
            viewState: 1
        });
    },

    updateQuizSettingsOnSave: function (newQuizSettings, isMandatory, isRevealed) {
        this.props?.getModuleActivities && this.props?.getModuleActivities()
        var defaultSave = this.state.needBreakDownReset;
        this.setState({
            quizSettings: newQuizSettings,
            isMandatory: isMandatory,
            isRevealed: isRevealed,
            needBreakDownReset: false
        }, function () {
            this.props.quizData.setMetaInformation(JSON.stringify(newQuizSettings));
            this.props.quizData.setIsMandatory(isMandatory);
            this.props.quizData.setIsRevealed(isRevealed);
            if (!defaultSave) {
                this.hideSettings();
            }
        });
    },

    switchToQuestion: function (questionNumber, sectionName) {
        this.setState({
            currentQuestionNumber: questionNumber,
            currentSectionName: sectionName
        });
    },

    gotoPreviousQuestion: function () {

        if (this.state.currentQuestionNumber === 1) {
            // go to previous section

            var sectionListing = this.state.quizQuestions.groupBy(function (questionItem) {
                return questionItem.sectionName;
            });

            var currentSectionIndex = sectionListing.findIndex(function (sectionItem) {
                return (JSON.parse(sectionItem.key) === this.state.currentSectionName);
            }, this);

            if (currentSectionIndex === 0) {
                // already in section 1
            } else {
                var previousSectionName = sectionListing[currentSectionIndex - 1].key;
                var previousSectionLastQuestion = sectionListing[currentSectionIndex - 1].values.length;
                this.switchToQuestion(previousSectionLastQuestion, JSON.parse(previousSectionName));
            }
        } else {
            this.switchToQuestion(this.state.currentQuestionNumber - 1, this.state.currentSectionName);
        }
    },

    gotoNextQuestion: function () {
        // check if this is last question in current section

        var currentSectionQuestionCollection = this.state.quizQuestions.filter(function (questionItem) {
            return (questionItem.sectionName === this.state.currentSectionName);
        }, this);

        if (currentSectionQuestionCollection.length === this.state.currentQuestionNumber) {

            //find next section name
            var sectionListing = this.state.quizQuestions.groupBy(function (questionItem) {
                return questionItem.sectionName;
            });

            var currentSectionIndex = sectionListing.findIndex(function (sectionItem) {
                return (JSON.parse(sectionItem.key) === this.state.currentSectionName);
            }, this);

            if (currentSectionIndex + 1 === sectionListing.length) {
                // last section
            } else {
                var nextSectionName = sectionListing[currentSectionIndex + 1].key;
                this.switchToQuestion(1, JSON.parse(nextSectionName));
            }

        } else {
            this.switchToQuestion(this.state.currentQuestionNumber + 1, this.state.currentSectionName);
        }


    },

    moveQuestionDown: function (fromPosition, toPosition) { // fromPosition is lesser than toPosition
        var removedElements = this.state.quizQuestions.splice(fromPosition, toPosition - fromPosition);
        this.state.quizQuestions.insertArrayAt(fromPosition - 1, removedElements);

        if (fromPosition === this.state.currentQuestionNumber) {
            this.setState({
                currentQuestionNumber: toPosition,
                quizQuestions: this.state.quizQuestions
            });
        } else {
            this.setState({
                quizQuestions: this.state.quizQuestions
            });
        }
    },

    moveQuestionUp: function (fromPosition, toPosition) { // fromPosition is greater than toPosition
        var removedElements = this.state.quizQuestions.splice(toPosition - 1, fromPosition - toPosition);
        this.state.quizQuestions.insertArrayAt(toPosition, removedElements);

        if (fromPosition === this.state.currentQuestionNumber) {
            this.setState({
                currentQuestionNumber: toPosition,
                quizQuestions: this.state.quizQuestions
            });
        } else {
            this.setState({
                quizQuestions: this.state.quizQuestions
            });
        }
    },

    displaySectionInput: function () {
        var toReturn = "", me = this;
        if (this.state.toDisplayNewSectionPopup) {
            var isValidWarning = "", isSectionRepeating = this.calculateIfSectionIsRepeating();
            if (isSectionRepeating) {
                isValidWarning = (<AppIcon iconCls="icon-alert" ctrCls="validity-indicator"/>);
            }
            toReturn = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="new-section-overlay">
                    <div className="new-section-container">
                        <div className="header">
                            <AppIcon iconCls={"icon-activities"} ctrCls="section-icon"/>
                            <div className="title">{S.getLocaleText("quizView.questionView.addNewSectionLabel")}</div>
                            {isValidWarning}
                        </div>
                        <SkilltronUI.util.ExpandingTextArea
                            onChange={this.setNewSectionName}
                            ctrCls="section-name"
                            maxCharacter={200}
                            placeholder={S.getLocaleText("quizView.questionView.enterSectionName")}
                            value={this.state.newSectionTitle}
                            focused={true}/>
                        <div className="button-container">
                            <AppButton buttonLabel={S.getLocaleText("common.proceed")}
                                       buttonCls="text-uppercase action"
                                       buttonData={false}
                                       disabled={this.state.newSectionTitle === "" || isSectionRepeating}
                                       clickHandler={function () {
                                           me.addNewQuestion(me.state.newSectionTitle, true)
                                       }}
                            />
                            <AppButton buttonLabel={S.getLocaleText("common.cancelButton")}
                                       buttonCls="text-uppercase secondary-button"
                                       buttonData={false}
                                       clickHandler={this.removeNewSectionPopup}
                            />
                        </div>
                        <AppButton buttonCls="close-popup secondary-button"
                                   clickHandler={this.removeNewSectionPopup}
                                   buttonData={true}
                                   buttonIconCls="icon-close-delete"/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
        return toReturn;
    },

    calculateIfSectionIsRepeating: function () {
        var isSectionNamePresent = false;
        var sectionListing = this.state.quizQuestions.groupBy(function (questionItem) {
            return questionItem.sectionName;
        });
        sectionListing.forEach(function (sectionItem) {
            if (!isSectionNamePresent) {
                isSectionNamePresent = (JSON.parse(sectionItem.key) === this.state.newSectionTitle);
            }
        }, this);
        return isSectionNamePresent;
    },

    setNewSectionName: function (value) {
        this.setState({newSectionTitle: value})
    },

    displayNewSectionPopup: function () {
        this.setState({toDisplayNewSectionPopup: true});
    },

    removeNewSectionPopup: function () {
        this.setState({toDisplayNewSectionPopup: false, newSectionTitle: ""});
    },

    addNewQuestion: function (sectionName, isNewSectionAddOperation) {
        var newQuestionObject = new Heuristix.model.quiz.MultipleChoiceQuestion({
            options: [
                new Heuristix.model.quiz.QuizQuestionContentItem(),
                new Heuristix.model.quiz.QuizQuestionContentItem(),
                new Heuristix.model.quiz.QuizQuestionContentItem(),
                new Heuristix.model.quiz.QuizQuestionContentItem()
            ]
        });
        var toInsertIndex;
        let newSectionId = 1;
        if (isNewSectionAddOperation) {
            // add new section at last position
            toInsertIndex = this.state.quizQuestions.length;
            newSectionId = (Math.maxOfArray([...new Set(this.state.quizQuestions?.map(q => q.sectionId))])) + 1
        } else {
            var sectionListing = this.state.quizQuestions.groupBy(function (questionItem) {
                return questionItem.sectionName;
            });
            var currentSectionIndex = sectionListing.findIndex(function (sectionItem) {
                return JSON.parse(sectionItem.key) === sectionName;
            });
            var questionIndex = 0;
            sectionListing.forEach(function (sectionItem, i) {
                if (i < currentSectionIndex) {
                    questionIndex = questionIndex + sectionListing[i].values.length;
                }
            });
            var currentSectionQuestions = (currentSectionIndex !== -1) ? sectionListing[currentSectionIndex].values.length : 0;
            toInsertIndex = currentSectionQuestions + questionIndex;

            const currentSection = this.state.quizQuestions.find(q => q.sectionName === sectionName);
            newSectionId = currentSection?.sectionId || 1;
        }

        this.state.quizQuestions.splice(toInsertIndex, 0, new Skilltron.model.quiz.QuizQuestion(newQuestionObject, null, sectionName, "", _, "", newSectionId));
        // this.state.quizQuestions.push(new Skilltron.model.quiz.QuizQuestion(newQuestionObject,null,sectionName));

        var currentSectionQuestionCollection = this.state.quizQuestions.filter(function (questionItem) {
            return (questionItem.sectionName === sectionName);
        }, this);
        var me = this;
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            viewStatus: Skilltron.ui.quiz.QuizViewStates.DRAFT,
            currentQuestionNumber: currentSectionQuestionCollection.length,
            quizQuestions: this.state.quizQuestions,
            currentSectionName: sectionName,
            toDisplayNewSectionPopup: false,
            newSectionTitle: ""
        }, function () {
            // sectionCollection
            if (isNewSectionAddOperation) {
                // scroll to last element
                if (me.refs["sectionCollection"]) {
                    me.refs["sectionCollection"].scrollToNewlyAddedSection();
                }
            }
        });
    },

    deleteQuestion: function (questionIndexToDelete, sectionName) {
        var quizQuestions = this.state.quizQuestions;     
        var quizSetting = this.state.quizSettings;
        quizQuestions.splice(questionIndexToDelete - 1, 1);
        var updatedSectionName = this.state.currentSectionName;
        var sectionListing = quizQuestions.groupBy(function (questionItem) {
            return questionItem.sectionName;
        });

        var currentSectionIndex = sectionListing.findIndex(function (sectionItem) {
            return (JSON.parse(sectionItem.key) === this.state.currentSectionName);
        }, this);
        if (currentSectionIndex === -1 && sectionListing.length > 0) {
            updatedSectionName = JSON.parse(sectionListing[0].key);            
        }

        if(quizQuestions.length === 0)
        {
            quizSetting.resetQuestionBreakDown();
            quizSetting.selectAllQuestions = true;
        }

        this.setState({
            loadingState: quizQuestions.length === 0 ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            currentQuestionNumber: this.state.currentQuestionNumber > 1 ? this.state.currentQuestionNumber - 1 : 1,
            quizQuestions: quizQuestions,
            currentSectionName: updatedSectionName
        }, function () {
            var editable = this.state.viewStatus === Skilltron.ui.quiz.QuizViewStates.DRAFT &&
                this.props.user.canEditActivity({ isPersonalized: this.state.isPersonalized }, this.props?.moduleType);

            if (editable) {
                this.updateQuizData(editable);
            }
        });
    },

    onQuestionDelete: function(questionIndexToDelete,sectionName)
    {
        var me = this;
        var quizSetting = this.state.quizSettings;
        var needBreakDownReset = false;
        if (!quizSetting.selectAllQuestions) {
            needBreakDownReset = this.isQuestionAllocationResetNeeded(null, questionIndexToDelete);
        }
        if (needBreakDownReset) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            yesButtonText={S.getLocaleText("common.delete")}
                            noButtonText={S.getLocaleText("common.cancelButton")}
                            onSubmit={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                                me.setState({
                                    needBreakDownReset: true
                                }, function () {
                                    me.deleteQuestion(questionIndexToDelete, sectionName);
                                    quizSetting.resetQuestionBreakDown();
                                    quizSetting.selectAllQuestions = true;
                                    me.setState({
                                        quizSettings: quizSetting
                                    },function()
                                    {
                                        me.openSettings(false);
                                        me.saveQuiz();
                                    });
                                });
                            }}
                            onCancel={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}
                            messageText={S.getLocaleText("quizView.questionView.questionDeleteWarning")}
                        />
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        } else {
            me.deleteQuestion(questionIndexToDelete, sectionName);
        }
    },

    isQuestionAllocationResetNeeded: function (sectionToDelete,questionIndexToDelete) {
        var resetNeeded = false;
        var quizSetting = this.state.quizSettings;
        var quizQuestions = this.state.quizQuestions;
        var me = this;
        if (questionIndexToDelete) {
            quizQuestions = quizQuestions.filter(function (question, index) {
                return index !== questionIndexToDelete - 1;
            });
            var qustionCollection = quizSetting.selectedQuestionCollection;
            var isAllSelectedQuestionsAvailable = true;
            qustionCollection.forEach(function(questionNo){
                var questionInMaster = quizQuestions.find(function(question)
                {
                    return question.questionNo === questionNo;
                });
                if(!questionInMaster)
                {
                    quizSetting.selectedQuestionCollection = quizSetting.getSelectedQuestionIds(me.state.quizQuestions);
                }
            });
        }
        var sectionListing = quizQuestions.groupBy(function (questionItem) {
            return questionItem.sectionName;
        });
        const sectionListingById = quizQuestions.groupBy(questionItem => questionItem?.sectionId);
        if (sectionToDelete) {
            sectionListing = sectionListing.filter(function (section) {
                return JSON.parse(section.key) !== sectionToDelete
            });
        }
        if (sectionListing.length > 0 && quizSetting.questionRandomisedBasedOn === Skilltron.model.quiz.QuizSettings.RandomisedState.SECTION_DIFFICULTY_BOTH) {
            var validQuestionsBreakDowns = quizSetting.questionBreakdown.filter(function (breakDown) {
                var allocatedValues = breakDown.valueCollection.filter(function (value) {
                    return value.value > 0;
                });
                return allocatedValues.length > 0;
            });
            var breakDownsWithoutSections = 0;
            if (validQuestionsBreakDowns.length > 0 && sectionListing.length > 0) {
                validQuestionsBreakDowns.forEach(function (breakDown) {
                    var breakDownSections = sectionListingById.filter(function (section) {
                        return JSON.parse(section.key) == breakDown.id;
                    });
                    if (breakDownSections.length === 0) {
                        breakDownsWithoutSections += 1;
                    }
                });
            }
            resetNeeded = breakDownsWithoutSections > 0;
            if (!resetNeeded) {
                var insufficientQuestionSections = 0;
                sectionListingById.forEach(function (section) {
                    var breakDownOfSection = quizSetting.questionBreakdown.find(function (breakDown) {
                        return breakDown.id == JSON.parse(section.key);
                    });
                    if (breakDownOfSection) {
                        var totalQuestionsAllocated = 0;
                        breakDownOfSection.valueCollection.forEach(function (collection) {
                            var difficultyLevelSectionQuestions = section.values.filter(function (value) {
                                return value.difficultyLevel === collection.id;
                            });
                            if (collection.value > difficultyLevelSectionQuestions.length) {
                                insufficientQuestionSections += 1;
                            }
                        });
                    }
                });
                resetNeeded = insufficientQuestionSections > 0;
            }
        } else {
            var inSufficientDiffcultyGroupCount = 0;
            if (sectionToDelete) {
                quizQuestions = quizQuestions.filter(function (question) {
                    return question.sectionName !== sectionToDelete;
                });
            }
            if (quizQuestions.length > 0) {
                quizSetting.questionBreakdown.forEach(function (breakDown) {
                    var currentDifficultyLevelQuestions = quizQuestions.filter(function (question) {
                        return question.difficultyLevel === breakDown.id;
                    });
                    if (currentDifficultyLevelQuestions.length < breakDown.value) {
                        inSufficientDiffcultyGroupCount += 1;
                    }
                });
                resetNeeded = inSufficientDiffcultyGroupCount > 0;
            }
        }
        return resetNeeded;
    },

    fireQuestionChanges: function (questionNumber, questionUpdateMethod, questionUpdateParams) {
        var currentSectionQuestionCollection = this.state.quizQuestions.filter(function (questionItem) {
            return (questionItem.sectionName === this.state.currentSectionName);
        }, this);
        var questionToUpdate = currentSectionQuestionCollection[this.state.currentQuestionNumber - 1];
        questionToUpdate[questionUpdateMethod].apply(questionToUpdate, questionUpdateParams);

        this.setState({ //TODO: Can use React update addon
            quizQuestions: this.state.quizQuestions
        }, function () {
            if (questionUpdateMethod === "setDifficultyLevel") {
                this.state.quizSettings.resetQuestionBreakDown();
            }
        });
    },
    existingQuizUpdate(sectionListingLength,answerExplanationArrayLength)
    { 
        this.setState(prevState => {
            let existingQuiz={ ...prevState.existingQuiz }
            existingQuiz.sectionLength=sectionListingLength,
            existingQuiz.answerExplanationLength= answerExplanationArrayLength                                 
            return { existingQuiz};                                
          })
    },
    quizExcelImportQuestions: function (questionsToImport, callback) {
        var quizQuestions = [];
        for (var i = 0; i < questionsToImport.length; i++) {

            var currentQuestion = questionsToImport[i];
            var options = [];
            for (var j = 0; j < currentQuestion.answerOptions.length; j++) {
                var currentAnswer = currentQuestion.answerOptions[j];
                if (currentAnswer === "") {
                    break;
                }
                else {
                    options.push(new Heuristix.model.quiz.QuizQuestionContentItem({
                        itemText: currentAnswer
                    }));
                }
            }
         
            var newQuestionObject = new Heuristix.model.quiz.MultipleChoiceQuestion({
                correctAnswer: currentQuestion.correctAnswer,
                z_correctAnswers: currentQuestion.z_correctAnswers,
                question: new Heuristix.model.quiz.QuizQuestionContentItem({
                    itemText: currentQuestion.questionText
                }),
                options: options
            });
            var questionExplanationText = (currentQuestion.questionExplanation === "") ? "" : JSON.stringify(Draft.convertToRaw(Draft.ContentState.createFromText(currentQuestion.questionExplanation)));
            quizQuestions.push(new Skilltron.model.quiz.QuizQuestion(newQuestionObject, currentQuestion.difficultyLevel, currentQuestion.sectionName, questionExplanationText));
        }
        var sectionListing = quizQuestions.groupBy(function (questionItem) {
            return questionItem.sectionName;
        })
        var answerExplanationArrayLength=quizQuestions.filter((questionItem) => {
            return (questionItem.questionExplanationText.replace(/<p><br[\/]?><[\/]?p>/g, '') !="")
        }).length;
        this.uploadingQuizUpdate(sectionListing.length,answerExplanationArrayLength)
        const sectionNames = [...new Set(quizQuestions?.map(q => q.sectionName))]
        var sortedQuestions = [];
        sectionListing.forEach(function (sectionItem) {
            sortedQuestions = sortedQuestions.concat(sectionItem.values);
        });
        sortedQuestions.forEach(q => {
            const newId = (sectionNames?.findIndex(s => s === q.sectionName)) + 1;
            q.sectionId = newId;
        });
        if (this.props.user.isMultiContentLanguageEnabled()) {
            this.getExistingQuizForImportCheck(sortedQuestions, JSON.parse(sectionListing[0].key), callback)
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                viewStatus: Skilltron.ui.quiz.QuizViewStates.DRAFT,
                currentQuestionNumber: 1,
                quizQuestions: sortedQuestions,
                currentSectionName: JSON.parse(sectionListing[0].key)
            });
        }
    },
    uploadingQuizUpdate(sectionListingLength,answerExplanationArrayLength){
        this.setState(prevState => {
                let uploadingQuiz={ ...prevState.uploadingQuiz }
                uploadingQuiz.sectionLength=sectionListingLength,
                uploadingQuiz.answerExplanationLength=answerExplanationArrayLength                              
                return { uploadingQuiz};                                 
              })
    },
    getExistingQuizForImportCheck: function (sortedQuestions, currentSectionName, callback) {
        var me = this;
        var getExistingQuizForImportCheck = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getExistingQuizForImportCheck?quizId={0}".format(this.props.quizId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var resp = JSON.parse(data);
                if (resp.length > 0) {
                    var quizQuestions = [];
                    for (var i = 0; i < resp.length; i++) {
                        var questionObject = Heuristix.Serializer.deSerialize(resp[i].serializedString);
                        questionObject.curateData(); // Reg backward compatibility for Quiz question object with z_correctAnswers
                        var quizQuestion = new Skilltron.model.quiz.QuizQuestion(questionObject, resp[i].difficultyLevel, resp[i].sectionName, resp[i].questionExplanationText, resp[i].questionNo);
                        quizQuestions.push(quizQuestion);
                    }
                    var sectionListing = quizQuestions.groupBy(function (questionItem) {
                        return questionItem.sectionName;
                    });
                    var answerExplanationArrayLength=quizQuestions.filter((questionItem) => {
                        return (questionItem.questionExplanationText.replace(/<p><br[\/]?><[\/]?p>/g, '') !="")
                    }).length;
                    
                    me.existingQuizUpdate(sectionListing.length,answerExplanationArrayLength)
                    var sortedExistingQuestions = [];
                    sectionListing.forEach(function (sectionItem) {
                        sortedExistingQuestions = sortedExistingQuestions.concat(sectionItem.values);
                    });

                    me.checkUpdateImportStatus(sortedExistingQuestions, sortedQuestions,currentSectionName, callback)

                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        viewStatus: Skilltron.ui.quiz.QuizViewStates.DRAFT,
                        currentQuestionNumber: 1,
                        quizQuestions: sortedQuestions,
                        currentSectionName: currentSectionName
                    });
                }
            }
        });
        getExistingQuizForImportCheck.submitRequest();
    },

    checkUpdateImportStatus: function (sortedExistingQuestions, sortedQuestions,currentSectionName, callback) {
        var isMirror = true;
        if (sortedExistingQuestions.length != sortedQuestions.length 
            || this.state.existingQuiz.sectionLength!=this.state.uploadingQuiz.sectionLength
            || this.state.existingQuiz.answerExplanationLength!=this.state.uploadingQuiz.answerExplanationLength) {
            isMirror = false;
        } 
        else {
            for (var j = 0; j < sortedExistingQuestions.length; j++) {
                isMirror = sortedExistingQuestions[j].isSameAs(sortedQuestions[j]);
                if (!isMirror) {
                    break;
                }
            }
        }

        if (isMirror) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                viewStatus: Skilltron.ui.quiz.QuizViewStates.DRAFT,
                currentQuestionNumber: 1,
                quizQuestions: sortedQuestions,
                currentSectionName: currentSectionName
            });
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
            callback();
        }
    },

    backToQuizView: function () {
        this.setState({
            viewState: 1
        });
    },

    setRevealedFromStorage: function () {
        var isRevealed = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.QUIZ_UPDATE_IS_REVEAL);
        this.setRevealedStatus(isRevealed === "true");
    },

    setRevealedStatus: function (value) {
        this.setState({
            isRevealed: value
        },function() {
            this.props.quizData.setIsRevealed(this.state.isRevealed);
        });
    },

    onDone: function () {
        var editable = this.state.viewStatus === Skilltron.ui.quiz.QuizViewStates.DRAFT &&
            this.props.user.canEditActivity({isPersonalized: this.state.isPersonalized}, this.props?.moduleType);

        if (editable) {
            this.updateQuizData(editable);
            this.checkSectionUpdates(null,this.props.onCancel); 
        } else {
            this.props.onDone({
                activityVolume: this.state.quizQuestions.length,
                isMandatory: this.state.isMandatory,
                isActivityValid: this.isQuizValid()
            });
        }
    },

    updateQuizData: function (editable) {
        var me = this;
        if (editable) {
            me.props.onDone({
                activityVolume: me.state.quizQuestions.length,
                metaInformation: JSON.stringify(me.state.quizSettings),
                isMandatory: me.state.isMandatory,
                isActivityValid: me.isQuizValid(),
                isRevealed: me.state.isRevealed
            });
        } else {
            me.props.onDone({
                activityVolume: me.state.quizQuestions.length,
                isMandatory: me.state.isMandatory,
                isActivityValid: me.isQuizValid()
            });
        }
    },

    isQuizValid: function () {
        var isQuizValid = this.state.quizQuestions.length > 0;
        this.state.quizQuestions.forEach(function (q, i) {
            isQuizValid = isQuizValid && q.isValid();
        });

        return this.props.user.isK12Segment() || isQuizValid;
    },

    changeSectionNameForQuestions: function (previousSectionName, updatedSectionName) {
        // check if there is same section Name
        var isSectionAlreadyPresent = this.state.quizQuestions.findIndex(function (questionItem) {
            return (questionItem.sectionName === updatedSectionName);
        });

        if (isSectionAlreadyPresent === -1) {
            this.state.quizQuestions.forEach(function (questionItem) {
                if (questionItem.sectionName === previousSectionName) {
                    questionItem.sectionName = updatedSectionName;
                }
            });
            this.setState({quizQuestions: this.state.quizQuestions, currentSectionName: updatedSectionName});
        } else {
            Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("quizView.questionView.sameSectionNameExists")});
        }


    },

    deleteSection: function (toDeleteSectionName) {
        var toDelete = {
            quizId: this.props.quizId,
            sectionName: toDeleteSectionName
        };
        
        var me = this;
        var updatedQuestionCollection = [];
        me.state.quizQuestions.forEach(function (questionItem) {
            if (questionItem.sectionName !== toDeleteSectionName) {
                updatedQuestionCollection.push(questionItem);
            }
        });
        var quizSetting = this.state.quizSettings;
        var needBreakDownReset = false;
        if(!quizSetting.selectAllQuestions)
        {
            needBreakDownReset = me.isQuestionAllocationResetNeeded(toDeleteSectionName);
        }
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.questionView.deletingSection").format(toDeleteSectionName)});
        var deleteSectionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/deleteSection"),
            parameterString: JSON.stringify(toDelete),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                quizSetting.questionBreakdown.findAndRemove(function(breakDown){
                    return breakDown.id === toDeleteSectionName;
                });
                if(needBreakDownReset || updatedQuestionCollection.length === 0)
                {
                    quizSetting.resetQuestionBreakDown();
                    quizSetting.selectAllQuestions = true;
                }
                // remove all questions
                if (updatedQuestionCollection.length > 0) {
                    var updatedSectionListing = updatedQuestionCollection.groupBy(function (questionItem) {
                        return questionItem.sectionName;
                    });
                    var firstSectionLabel = JSON.parse(updatedSectionListing[0].key);
                    me.setState({
                        quizQuestions: updatedQuestionCollection,
                        quizSettings: quizSetting,
                        needBreakDownReset: needBreakDownReset,
                        currentSectionName: firstSectionLabel
                    }, function () {
                        if (needBreakDownReset || me.state.quizQuestions.length === 0) {
                            me.openSettings(false);
                        }
                    });
                } else {
                    me.setState({
                        quizQuestions: [],
                        currentQuestionNumber: 1,
                        quizSettings: quizSetting,
                        needBreakDownReset: needBreakDownReset,
                        currentSectionName: S.getLocaleText("quizView.questionView.section1Label"),
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    }, function () {
                        if (needBreakDownReset) {
                            me.openSettings(false);
                        }
                    });
                }
                var editable = me.state.viewStatus === Skilltron.ui.quiz.QuizViewStates.DRAFT &&
                me.props.user.canEditActivity({ isPersonalized: me.state.isPersonalized }, this.props?.moduleType);

                if (editable) {
                    me.updateQuizData(editable);
                }
            }
        });
        deleteSectionOperation.submitRequest();
    },

    changeSectionNameForQuestion: function (toQuestionId, toSetSectionName) {
        var toUpdateQuestion = this.state.quizQuestions.find(function (questionItem) {
            return (questionItem.questionId === toQuestionId);
        });

        toUpdateQuestion.sectionName = toSetSectionName;

        this.setState({quizQuestions: this.state.quizQuestions});
    },

    exportToExcel: function (callback) {
        var excelColumns = [
            {
                fieldName: 'sno',
                fieldDisplayName: "Sno"
            }, {
                fieldName: 'questionText',
                fieldDisplayName: "Question Text"
            },
            {
                fieldName: 'option1',
                fieldDisplayName: "A"
            },
            {
                fieldName: 'option2',
                fieldDisplayName: "B"
            },
            {
                fieldName: 'option3',
                fieldDisplayName: "C"
            },
            {
                fieldName: 'option4',
                fieldDisplayName: "D"
            },
            {
                fieldName: 'option5',
                fieldDisplayName: "E"
            },
            {
                fieldName: 'option6',
                fieldDisplayName: "F"
            },
            {
                fieldName: 'correctAnswers',
                fieldDisplayName: "Correct Answer"
            },
            {
                fieldName: 'difficulty',
                fieldDisplayName: "Difficulty"
            },
            {
                fieldName: 'sectionName',
                fieldDisplayName: "Section"
            },
            {
                fieldName: 'questionExplanationText',
                fieldDisplayName: "Answer Explanation"
            }
        ];

        var exportData = [];
        var correctAnswerList = ["A", "B", "C", "D", "E", "F"];
        this.state.quizQuestions.forEach(function (data, index) {
            var question = {};
            question.sno = index + 1;
            question.questionText = this.getExportText(data.questionObject.question.itemText);
            var answerList = [];
            data.questionObject.z_correctAnswers.forEach(function (answer) {
                answerList.push(correctAnswerList[answer - 1]);
            });
            question.correctAnswers = answerList.join(",");
            question.difficulty = data.difficultyLevel;
            question.sectionName = data.sectionName;
            if (data.questionExplanationText) {
                question.questionExplanationText = data.getQuestionExplanation(data.questionExplanationText);
            }
            else {
                question.questionExplanationText = "";
            }

            data.questionObject.options.forEach(function (item, index) {
                question["option" + (index + 1)] = this.getExportText(item.itemText);
            }, this);
            exportData.push(question);
        }, this);

        var activityAnalyticsExportData = {
            excelFields: excelColumns,
            data: exportData,
            workSheetName: "Quiz-Activity-Questions"
        };

        var me = this;
        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(activityAnalyticsExportData)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("QuizActivityQuestions", moment().format('MM-DD-YYYY HH:MM'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                callback();
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },

    getSelectedQuestionIds: function (data) {
        if(data.quizQuestions.length > 0)
        {
            //calculate random questions at client side so that all learners get same question  set
            var selectedQuestions = [];
            var filterCriteriaCollection = data.quizSettings.questionBreakdown;
            var sectionListing = data.quizQuestions.groupBy(function (questionItem) {
                return questionItem?.sectionId;
            });
            var difficultyListing = data.quizQuestions.groupBy(function (questionItem) {
                return questionItem.difficultyLevel;
            });

            if (data.quizSettings.isRandomisedOnSectionsAndDifficulty()) {
                filterCriteriaCollection.forEach(function (criteriaItem) {
                    var selectedSection = sectionListing.find(function (sectionItem) {
                        return (sectionItem.key.replace(/['"]+/g, '') == criteriaItem.id);
                    });

                    criteriaItem.valueCollection.forEach(function (difficultyLevelBreakdown) {
                        var sectionLevelDifficultyListing = selectedSection?.values.filter(function (sectionLevelQuestion) {
                            return (sectionLevelQuestion.difficultyLevel === difficultyLevelBreakdown.id);
                        });
                        if (sectionLevelDifficultyListing?.length > 0) {
                            var selectedRandomisedQuestions = this.getRandomQuestion(sectionLevelDifficultyListing, difficultyLevelBreakdown.value);
                            selectedQuestions = selectedQuestions.concat(selectedRandomisedQuestions);
                        }
                    }, this);
                }, this);
            } else {
                filterCriteriaCollection.forEach(function (criteriaItem) {
                    var selectedDifficultyItem = difficultyListing.find(function (sectionItem) {
                        return (parseInt(sectionItem.key) == criteriaItem.id);
                    });
                    if (selectedDifficultyItem) {
                        selectedQuestions = selectedQuestions.concat(this.getRandomQuestion(selectedDifficultyItem.values, criteriaItem.value));
                    }
                }, this);
            }

            var selectedQuestionIds = selectedQuestions.map(function (questionItem) {
                return questionItem.questionNo;
            });

            return selectedQuestionIds;
        }else {
            var quizSetting = this.state.quizSettings;
            quizSetting.resetQuestionBreakDown();
            quizSetting.selectedQuestionCollection = [];
            quizSetting.selectAllQuestions = true;
            this.setState({
                quizSettings: quizSetting
            });
        }
    },

    // https://stackoverflow.com/questions/19269545/how-to-get-n-no-elements-randomly-from-an-array
    getRandomQuestion: function (fromArray, count) {
        var result = new Array(count),
            len = fromArray.length,
            taken = new Array(len);

        while (count--) {
            var x = Math.floor(Math.random() * len);
            result[count] = fromArray[x in taken ? taken[x] : x];
            taken[x] = --len in taken ? taken[len] : len;
        }
        return result;
    },

    getExportText: function (data) {
        if (data.match(/<img/)) {
            return data;
        } else {
            var div = document.createElement("div");
            div.innerHTML = data;
            return div.textContent || div.innerText || "";
        }
    },

    updateState(newState,callback = Utils.emptyFn){
        this.setState(newState,callback());
    }
});
