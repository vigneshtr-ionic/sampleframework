Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

var ALERT_TYPES = {
    TIMED_QUIZ: 1,
    CORRECT_ANSWER: 2,
    WRONG_ANSWER: 3,
    TIMED_OUT: 4,
    REATTEMPT_QUIZ: 5
};

var pageLoadState = {};

SkilltronUI.view.FlashcardActivityPageViewV2 = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        flashCardPage:React.PropTypes.object,
        onSelectCurrentItem:React.PropTypes.func,
        activeItem:React.PropTypes.object,
        onSaveOperation:React.PropTypes.func,
        isLearner:React.PropTypes.bool,
        deleteCurrentPage:React.PropTypes.func,
        onItemDeletion:React.PropTypes.func,
        isDeletionOverlayVisible:React.PropTypes.bool,
        cancelDeletion:React.PropTypes.func,
        canEdit:React.PropTypes.bool,
        activityId:React.PropTypes.number,
        isPageActive:React.PropTypes.bool,
        isItemsToBeLoaded:React.PropTypes.bool,
        emptyMessage:React.PropTypes.string,
        onQuestionSubmit:React.PropTypes.func,
        onConvertTextToSpeechClick: React.PropTypes.func,
        editImage: React.PropTypes.func,
        isQuickPreview: React.PropTypes.bool,
        onItemUpdate: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            flashCardPage:{},
            onSelectCurrentItem:Utils.emptyFn,
            onSaveOperation:Utils.emptyFn,
            isLearner:true,
            deleteCurrentPage:Utils.emptyFn,
            onItemDeletion:Utils.emptyFn,
            isDeletionOverlayVisible:false,
            cancelDeletion:Utils.emptyFn,
            canEdit:false,
            isPageActive:false,
            emptyMessage:"",
            onQuestionSubmit:Utils.emptyFn,
            canAnimate: false,
            isItemsToBeLoaded: false,
            isQuickPreview: false,
            onConvertTextToSpeechClick: Utils.emptyFn,
            onRecordAudioClick: Utils.emptyFn,
            onItemUpdate: Utils.emptyFn
        };
    },


    getInitialState: function () {
        return {
            isFileNotSupported: false,
            pageBackgroundImage: '',
            autoTriggerFileSelector: false,
            isClearTemplateOverlayVisible: false,
            isPageBackgroundImageOverlayVisible: false,
            userSelectedOption: [],
            activeItem: null,
            showAlert: false,
            alertType: ALERT_TYPES.TIMED_QUIZ,
            rendered: false,
            loaded: false,
            loadedItemsCount: 0,
            matchSources: [],
            matchTargets: [],
            isBGOpacityChangeInProgress: false,
            isExplanationExpanded: true,
            quizReattemptCount: 0
        };
    },

    componentDidMount: function () {
        var state = {};
        var page = this.props.flashCardPage;
        if(page.pageItems.filter(function(item){ return !item.isText(); }).length === 0
            || !this.props.isLearner){
            state['loaded'] = true;
        }
        if (page.pageItems.length === 0) {
            state['loadingState'] = SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY;
        } else {
            state['loadingState'] = SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE;
        }
        var pageBackgroundImage = '', pageMetaData = page.pageMetaData;
        if(pageMetaData.getBackgroundUrl() != '') {
            pageBackgroundImage = "url('" + pageMetaData.getBackgroundUrl() + "')";
            state['pageBackgroundImage'] = pageBackgroundImage;
        }

        if(this.props.isPageActive){
            this.checkAndInitializeAudio();
        }

        // if(this.props.isLearner
        //     && page.pageMetaData.isQuiz()
        //     && page.pageMetaData.questionConfig.getIsMandatory()
        //     && !page.pageMetaData.questionResponse.isAnswered()
        //     && page.pageMetaData.questionConfig.getDuration() > 0
        // ){
        //     state['showAlert'] = true;
        //     state['alertType'] = ALERT_TYPES.TIMED_QUIZ;
        // }

        var matchOptions = this.getShuffledMatchOptions();
        state['matchSources'] = matchOptions.matchSources;
        state['matchTargets'] = matchOptions.matchTargets;

        if(this.props.isLearner
            && page.pageMetaData.canReattemptQuiz() && !this.props.isCompleted){
            state['showAlert'] = true;
            state['alertType'] = ALERT_TYPES.REATTEMPT_QUIZ;
        }
        if (this.props.isCompleted || this.props.flashCardPage.pageMetaData.questionResponse?.isAnswered()) {
            state['quizReattemptCount'] = this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount() + 1;
        } else {
            state['quizReattemptCount'] = pageMetaData.questionResponse?.pastAttemptsCount ? pageMetaData.questionResponse?.pastAttemptsCount + 1 : 0;
        }
        this.setState(state);
        this.updateRenderedState();
    },

    getShuffledMatchOptions: function(){
        var page = this.props.flashCardPage;
        var response = {matchSources: [], matchTargets: []};
        if(this.props.isLearner
            && page.pageMetaData.isQuiz()
            && page.pageMetaData.questionConfig.getIsMatchOptions()
        ){
            //construct source and target pageitems
            var notQuestion = function(item){ return item.itemContent.group !== 'question'; };
            var pageItems = page.pageItems.filter(notQuestion);
            var isSource = function(item){ return item.itemContent.matchEntityType === 'source'; };
            var isTarget = function(item){ return item.itemContent.matchEntityType === 'target'; };
            var toArray = function(item){return [].concat(item);};
            response['matchSources'] = pageItems.filter(isSource).map(toArray);
            response['matchTargets'] = this.shuffle(pageItems.filter(isTarget)).map(toArray);
        }
        return response;
    },

    updateRenderedState: function(){
        if( !this.state.rendered && (
                !this.props.isLearner
                || !this.props.canAnimate
                || this.props.isPageActive || this.props.isItemsToBeLoaded)
        ){
            this.setState({
                rendered: true
            })
        }
    },

    componentDidUpdate: function(){
        this.updateRenderedState();
    },

    componentWillReceiveProps: function(nextProps){
        var audioPlayer = this.audioPlayer;
         if( !!audioPlayer && audioPlayer.playing() && this.props.isLearner && !this.props?.isPauseAudioPlayer && nextProps?.isPauseAudioPlayer){
            audioPlayer.pause();
        }
        else if(!!audioPlayer && !audioPlayer.playing() && this.props.isLearner && this.props?.isPauseAudioPlayer && !nextProps?.isPauseAudioPlayer){
            audioPlayer.play();
        }
        
        if(!nextProps.isPageActive && !!audioPlayer && audioPlayer.playing()){
            audioPlayer.pause();
         } else if (!this.props.isPageActive && nextProps.isPageActive && !!audioPlayer && !audioPlayer.playing() && (this.props.isLearner && this.state.loaded) && !nextProps?.isPauseAudioPlayer) {
            audioPlayer.play();
         }

        //if this page is quiz template and audioplayer
        //exists then destroy the player
        if(nextProps.flashCardPage.isQuiz() && !!audioPlayer){
            audioPlayer.off();
            audioPlayer.unload();
            this.audioPlayer = null;
            this.setState({
                totalDuration: 0,
                audioPlayingDuration: 0
            });
        }
        this.checkAndInitializeAudio();
    },

    checkAndInitializeAudio: function(){
        clearInterval(this.state.repeatHandler);
        if((this.hasAudioUrl() && !this.audioPlayer)){
            var me = this;
            var audioPlayer = new Howl({
                src: [this.getAudioItem().getAudioUrl()],
                autoplay: this.props.isPageActive && (this.props.isLearner && this.state.loaded),
                onload: function(){ me.props.isLearner && me.onPageItemLoaded(); },
                onloaderror: function(){ me.props.isLearner && me.onPageItemLoaded(); }
            });
            this.audioPlayer= audioPlayer;
            this.setState({},function () {
                this.bindAudioEvents(audioPlayer);
            });
        }
        if(!this.hasAudioUrl() && !!this.audioPlayer){ // remove audioPlayer if not needed
            this.audioPlayer.pause();
            this.audioPlayer.off();
            this.audioPlayer.unload();
            this.audioPlayer= null;
        }
    },

    componentWillUnmount: function(){
        clearInterval(this.state.repeatHandler);
        if(!!this.audioPlayer){
            this.audioPlayer.off();
            this.audioPlayer.unload();
        }
        delete pageLoadState[this.props.flashCardPage.pageId];
    },

    getAudioItem: function(){
        return this.props.flashCardPage.getAudioItems()[0];
    },

    hasAudio: function () {
        return this.props.flashCardPage.hasAudioItem();
    },

    hasAudioUrl: function(){
        var audioItem = this.getAudioItem();
        if(!!audioItem && audioItem.getAudioUrl() != ''){
            return true;
        }
        return false;
    },

    bindAudioEvents: function(audioPlayer){
        var me = this;
        clearInterval(me.state.repeatHandler);
        audioPlayer.on("load", function(){
            if(me.props.isPageActive && (me.props.isLearner && me.state.loaded) && !audioPlayer.playing()){
                audioPlayer.play();
            }
        });
        audioPlayer.on("play", function(){
            clearInterval(me.state.repeatHandler);
            me.pauseVideoPlayer();
            var repeatHandler = setInterval(function(){
                //stop playing if page is not active
                if(!me.props.isPageActive){
                    audioPlayer.pause();
                }
                me.setState({
                    audioPlayingDuration: audioPlayer.seek()
                });
            }, 300);
            me.setState({
                repeatHandler: repeatHandler
            });
        });
        audioPlayer.on("pause", function(){
            clearInterval(me.state.repeatHandler);
            me.setState({});
        });
        audioPlayer.on("stop", function(){
            clearInterval(me.state.repeatHandler);
            me.setState({});
        });
        audioPlayer.on("end", function(){
            clearInterval(me.state.repeatHandler);
            me.setState({
                audioPlayingDuration: audioPlayer.duration()
            });
        });
    },

    pauseVideoPlayer () {
        const videoPageItem = this.props.flashCardPage.pageItems.find(item => item?.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.VIDEO);
        if (videoPageItem) {
            this.refs["pageItem_{0}".format(videoPageItem?.pageItemId)].pauseVidePlay();
        }   
    },

    getAddItemButtons: function(disableIcon){
        var deletePageButton = "";
        var addItemButtons = "";
        if (this.props.flashActivity.flashcardPages.length > 1) {
            deletePageButton = (
                <AppButton buttonIconCls="icon-trash"
                           buttonCls="add-item delete-page-button secondary-button cancellation"
                           clickHandler={this.props.displayDeletionOverlayForPage}/>
            );
        }
        if(!this.props.isQuizTemplate){
            addItemButtons = [
                <AppButton buttonIconCls="icon-video" buttonCls="add-item text-uppercase"
                           clickHandler={this.addItemToFlashCard} disabled={disableIcon}
                           buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.VIDEO}/>,
                <AppButton buttonIconCls="icon-text-item" buttonCls="add-item text-uppercase"
                           clickHandler={this.addItemToFlashCard} disabled={disableIcon}
                           buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.TEXT}/>,
                <AppButton buttonIconCls="icon-image-item" buttonCls="add-item text-uppercase"
                           clickHandler={this.addItemToFlashCard} disabled={disableIcon}
                           buttonData={Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE}/>
            ];
        }
        return (
            <div className="add-view-buttons-container">
                {deletePageButton}
                {addItemButtons}
            </div>
        );
    },

    showEmptyData: function () {
        return this.getPageRender();
    },

    getPageRender: function(){
        var me = this;
        var toRenderBubbles = "", clearTemplateButton = '';
        var disableIcon = false;
        var pageId = this.props.flashCardPage.pageId;
        var pageMetaData = this.props.flashCardPage.pageMetaData;
        var pageBackgroundImage = "url('" + pageMetaData.getBackgroundUrl() + "')";
        var hasBackgroundImage = pageMetaData.getBackgroundUrl() !== '';
        var questionConfig = this.props.flashCardPage.pageMetaData.questionConfig;
        if(this.props.flashCardPage.pageMetaData.getTemplateId() !== '') {
            disableIcon = true;
            if (this.props.canEdit) {
                clearTemplateButton = (
                    <AppButton buttonCls="clear-template" clickHandler={this.clearTemplate}/>
                );
            }
        }
        if (this.props.canEdit) {
            toRenderBubbles = (this.getAddItemButtons(disableIcon));
        }

        var isQuiz = this.props.flashCardPage.pageMetaData.isQuiz();
        var isTimedQuiz = isQuiz
            && this.props.flashCardPage.pageMetaData.questionConfig.getIsMandatory()
            && this.props.flashCardPage.pageMetaData.questionConfig.getDuration() > 0;

        if(this.props.isLearner
            && this.props.canAnimate
            && !this.props.isPageActive
            && !this.state.rendered){
            return (null);
        }

        var alignmentCls = '';
        if(this.props.flashCardPage.pageMetaData.contentAlignment !== Skilltron.model.flashcard.FlashcardPageMetaData.ALIGNMENT_TYPES.NONE){
            alignmentCls = 'flex-alignment';
            switch (this.props.flashCardPage.pageMetaData.contentAlignment) {
                case Skilltron.model.flashcard.FlashcardPageMetaData.ALIGNMENT_TYPES.CENTER:
                    alignmentCls += ' flex-center';
                    break;
                case Skilltron.model.flashcard.FlashcardPageMetaData.ALIGNMENT_TYPES.FLEX_START:
                    alignmentCls += ' flex-start';
                    break;
                case Skilltron.model.flashcard.FlashcardPageMetaData.ALIGNMENT_TYPES.FLEX_END:
                    alignmentCls += ' flex-end';
                    break;
                case Skilltron.model.flashcard.FlashcardPageMetaData.ALIGNMENT_TYPES.SPACE_AROUND:
                    alignmentCls += ' flex-space-around';
                    break;
                case Skilltron.model.flashcard.FlashcardPageMetaData.ALIGNMENT_TYPES.SPACE_BETWEEN:
                    alignmentCls += ' flex-space-between';
                    break;
                case Skilltron.model.flashcard.FlashcardPageMetaData.ALIGNMENT_TYPES.SPACE_EVENLY:
                    alignmentCls += ' flex-space-evenly';
                    break;
                default:
                    alignmentCls = '';
                    break;
            }
        }

        var totalPageItems = this.props.flashCardPage.pageItems.length;
        var loadedItemsCount = this.state.loadedItemsCount;
        var background = "initial";
        var color = "initial"
        var backgroundDiv = "";
        var containerStyle ={};
        var opacity = 1;
        if(this.props.isLearner && this.props.previewLayout === "fixed" && (this.props.canAnimate || this.props.isQuickPreview)) {
            background = "white";
            color = isQuiz ? "black" : (this.props.themeBackgroundColor || "black");
            containerStyle.opacity = (this.props.flashCardPage.pageMetaData.getBackgroundOpacity() / 100);
            containerStyle.background = hasBackgroundImage ? pageBackgroundImage : this.getLinearGradient(this.props.themeBackgroundColor || "white");
            backgroundDiv = <div className={"fixed-background"}
                                 style={containerStyle}></div>
            opacity = 1
        } else {
            if(this.props.previewLayout === "fixed") {
                background = "White";
            } else {
                background = hasBackgroundImage ? pageBackgroundImage : (isQuiz ? "white" : this.getLinearGradient(this.props.themeBackgroundColor || "white"));
            }
            color = isQuiz ? "black" : (this.props.themeColor || "black");
            opacity = (this.props.flashCardPage.pageMetaData.getBackgroundOpacity() / 100);
        }

        return (
            <div className={"flashcard-page-container page_{0} {1} {2} {3} {4}".format(
                pageId,
                isQuiz ? "quiz" : "",
                isTimedQuiz ? "timed-quiz" : "",
                (this.props.isLearner && this.props.canAnimate) ? "animate" : "",
                this.props.canEdit ? 'edit-flashcard' : ''
            )}
                 onClick={this.removeItemFocus}>
                {backgroundDiv}
                <div className={"flashcard-page {0}".format(this.props.canEdit ? 'edit' : '')}>
                    {this.getQuizTimer()}
                    {this.getAlert()}
                    {this.getExplanation()}
                    {
                        this.props.canEdit ?
                            <div className="template-drop-indicator">
                                <p>{S.getLocaleText("flashCardView.dropTemplateMsg")}</p>
                            </div>
                            :(null)
                    }
                    {
                        (this.props.isLearner && totalPageItems > 0 && this.props.canAnimate)
                            ? (<div className={"page-load-indicator {0}".format(this.state.loaded ? "hide-progress": "")}>
                                {S.getLocaleText("loadingMask.defaultLoadingMessage")}
                                <span className="page-load-progress-container">
                                    <span className="page-load-progress"
                                          style={{
                                              width: "{0}%".format(100 * loadedItemsCount / totalPageItems)
                                          }}></span>
                                </span>
                            </div>)
                            : (null)
                    }
                    <div className="flashcard-page-background"
                         style={{
                             background: background,
                             color: color,
                             opacity: opacity
                         }}>
                    </div>
                    {this.getAudioFlashcardPageItems()}
                    <div className={"item-collection {0}".format(this.hasAudio() ? "with-audio" : "")}>
                        <Scrollbars className={"item-collection-scrollbar {0}".format(alignmentCls)}>
                            {this.getNonAudioFlashcardPageItems()}
                        </Scrollbars>
                    </div>
                    {toRenderBubbles}
                    {clearTemplateButton}
                    {this.getAddAnswerButton()}
                    {this.renderDeletionOverlay()}
                    {this.renderPageOverrideOverlay()}
                    {this.renderEmptyMessage()}
                    {this.renderClearTemplateOverlay()}
                </div>

                {
                    !this.props.isLearner ? (
                        <div className={"flashcard-editor-toolbar-" + this.props.activePageIndex}>
                            <Scrollbars>
                                {
                                    !this.props.isQuizTemplate ?
                                        ( this.props.canEdit ? this.getBackgroundPicker() : (null) ) :
                                        <div className="flashcard-quiz-toolbar-container">
                                            <div className="quiz-toolbar-header">{S.getLocaleText("flashCardView.questionSettingsLabel")}</div>
                                            <div className="quiz-toolbar-content">
                                                <div className="form-group">
                                                    <label>{S.getLocaleText("flashCardView.correctAnswerScoreLabel")} </label>
                                                    <input
                                                        type="number" min="0"
                                                        disabled={!this.props.canEdit}
                                                        value={questionConfig.getScore()}
                                                        onChange={this.setQuizScore}
                                                        onBlur={this.validateQuizScore}/>
                                                </div>
                                                <div className="form-group">
                                                    <label>{S.getLocaleText("flashCardView.wrongAnswerScoreLabel")} </label>
                                                    <input type="number"
                                                           disabled={!this.props.canEdit}
                                                           value={questionConfig.getNegativeScore()}
                                                           onChange={this.setQuizNegativeScore}
                                                           onBlur={this.validateQuizNegativeScore}/>
                                                </div>
                                                {
                                                    questionConfig.getIsMatchOptions()
                                                        ? (null)
                                                        : [
                                                            <div className="form-group">
                                                                <label>{S.getLocaleText("flashCardView.multiChoiceLabel")} </label>
                                                                <SkilltronUI.util.Checkbox
                                                                    disabled={!this.props.canEdit}
                                                                    checked={questionConfig.getIsMultiChoice()}
                                                                    onCheckboxChange={this.toggleQuizMultiChoice}/>
                                                            </div>,
                                                            <div className="form-group">
                                                                <label>{S.getLocaleText("flashCardView.mandatoryLabel")} </label>
                                                                <SkilltronUI.util.Checkbox
                                                                    disabled={!this.props.canEdit}
                                                                    checked={questionConfig.getIsMandatory()}
                                                                    onCheckboxChange={this.toggleQuizMandatory}/>
                                                            </div>
                                                        ]
                                                }
                                                {questionConfig.getIsMandatory() ?
                                                    <div className="form-group">
                                                        <label>{S.getLocaleText("flashCardView.durationLabel")} </label>
                                                        <input type="number" min="0" max="3599"
                                                               disabled={!this.props.canEdit}
                                                               value={questionConfig.getDuration()}
                                                               onChange={this.setQuizDuration}
                                                               onBlur={this.validateQuizDuration}/>
                                                    </div>
                                                    : ''
                                                }
                                                <div className="form-group">
                                                    <label>{S.getLocaleText("flashCardView.reattemptsLabel")} </label>
                                                    <input
                                                        type="number" min="0"
                                                        disabled={!this.props.canEdit}
                                                        value={questionConfig.getReattemptCount()}
                                                        onChange={this.setReattemptCount}
                                                        onBlur={this.validateReattemptCount}/>
                                                </div>

                                            </div>
                                        </div>
                                }
                                { this.getAudioRenderer() }
                                <div className={"flashcard-text-editor-{0} {1}".format(this.props.activePageIndex, this.props.isQuizTemplate ? "quiz-template" : "")}>
                                    <div className="header">{S.getLocaleText("flashCardView.textStylesLabel")}</div>
                                    <div className={"toolbar-content-" + this.props.activePageIndex}>
                                    </div>
                                    {
                                        pageMetaData.getBackgroundUrl() !== ''
                                        && this.state.activeItem
                                        && this.state.activeItem.isText() ?
                                            (
                                                [
                                                    <div className="slider-container">
                                                        <div>{S.getLocaleText("flashCardView.backgroundOpacityLabel")} </div>
                                                        <RangeSlider
                                                            min={0}
                                                            max={100}
                                                            value={this.state.activeItem.getBackgroundOpacity()}
                                                            onChange={this.handleOpacityChange}
                                                            onChangeComplete={this.handleOpacityChange}
                                                        />
                                                        <span>{this.state.activeItem.getBackgroundOpacity()}</span>
                                                    </div>,
                                                    <div className="gradient-options">
                                                <span   className={"no-gradient {0}".format(
                                                    this.state.activeItem.getBackgroundGradientDirection() === Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.NONE ?
                                                        "active" :
                                                        ""
                                                )}
                                                        onClick={this.setBackgroundGradientDirection.bind(null, Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.NONE)}
                                                ></span>
                                                        <span   className={"to-bottom {0}".format(
                                                            this.state.activeItem.getBackgroundGradientDirection() === Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.TOP_TO_BOTTOM ?
                                                                "active" :
                                                                ""
                                                        )}
                                                                onClick={this.setBackgroundGradientDirection.bind(null, Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.TOP_TO_BOTTOM)}
                                                        ></span>
                                                        <span   className={"to-top {0}".format(
                                                            this.state.activeItem.getBackgroundGradientDirection() === Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.BOTTOM_TO_TOP ?
                                                                "active" :
                                                                ""
                                                        )}
                                                                onClick={this.setBackgroundGradientDirection.bind(null, Skilltron.model.flashcard.FlashcardPageItem.GRADIENT_DIRECTION.BOTTOM_TO_TOP)}
                                                        ></span>
                                                    </div>
                                                ]
                                            )
                                            : (null)
                                    }
                                </div>
                                {   this.props.isQuizTemplate
                                    ? (
                                        <div className="flashcard-text-editor explanation-settings">
                                            <div className="header">{S.getLocaleText("flashCardView.explanationLabel")}</div>
                                            {
                                                this.props.canEdit
                                                    ? <div className="toolbar-content" id={"explanationToolbarCtr_{0}".format(pageId)}></div>
                                                    : (null)
                                            }
                                            <FroalaEditor
                                                key={"page_{0}_explanation".format(pageId)}
                                                ref={"questionExplanationEditor_{0}".format(pageId)}
                                                tag='textarea'
                                                config={this.getEditorConfig()}
                                                model={this.props.flashCardPage.pageMetaData.questionConfig.getExplanation() || ''}
                                                onModelChange={this.handleExplanationContentChange}/>
                                        </div>
                                    ) : (null)
                                }
                            </Scrollbars>
                        </div>
                    ) : (null)
                }
            </div>
        );
    },

    getEditorConfig: function(){
        var me = this;
        return {
            height: 150,
            toolbarContainer: '#explanationToolbarCtr_{0}'.format(this.props.flashCardPage.pageId),
            fontSize: Array.apply(null, {length: 40}).map(function(n, i){return (8 + i).toString();}).concat(['42', '48', '60', '72', '96']),
            toolbarButtons: ['bold', 'italic', 'underline', 'color', 'align', 'fontSize', 'fontFamily', 'lineHeight', 'formatOL', 'formatUL'],
            charCounterCount: false,
            keepFormatOnDelete: true,
            quickInsertTags: [],
            placeholderText: S.getLocaleText("flashCardView.textPlaceHolder"),
            toolbarVisibleWithoutSelection: true,
            key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname),
            fontFamilySelection: true,
            fontFamily: {
                'Custom-Regular'              : 'Regular',
                'Custom-Medium'               : 'Medium',
                'Custom-SemiBold'             : 'Semibold',
                'Custom-Bold'                 : 'Bold',
                "Roboto,sans-serif"             : 'Roboto',
                "Oswald,sans-serif"             : 'Oswald',
                "Montserrat,sans-serif"         : 'Montserrat',
                "'Open Sans Condensed',sans-serif"        : 'Open Sans',
                "Lato,sans-seriff"              :"Lato",
                "Source Sans Pro,sans-seriff"   :"Source Sans Pro",
                "Raleway,sans-seriff"           :"Raleway"
            },
            events: {
                'froalaEditor.initialized': function (e, editor) {
                    if (!me.props.canEdit) {
                        editor.edit.off();
                        editor.toolbar.hide();
                    }
                    editor.events.on('drop', function (dropEvent) {
                        dropEvent.preventDefault();
                        return false;
                    }, true);
                }
            }
        }
    },

    handleExplanationContentChange: function(){
        const editValue = new Date().valueOf();
        var pageId = this.props.flashCardPage.pageId;
        var editorContent = this.refs["questionExplanationEditor_{0}".format(pageId)].$editor.html();
        this.props.flashCardPage.pageMetaData.questionConfig.setExplanation(editorContent);
        this.props.flashCardPage.pageItems.forEach(item => {
            const itemMetaData = item.getItemMetaData();
            item.setItemMetaData(Utils.extend(itemMetaData || {}, {
                editVersion: itemMetaData?.editVersion,
                explanationEditVersion: editValue
            }));
        })
    },

    getAudioRenderer: function(){
        return (
            (this.props.isQuizTemplate || !this.props.canEdit) ? "" :
                ((this.hasAudio() || this.state.isAudioFileNotSupported) ?
                        <div className="flashcard-page-audio-toolbar-container"  title={((this.getAudioItem() && this.getAudioItem().getItemContent()) || {}).filename}>
                            {this.getAudioFileNotSupportedMessage()}
                            {this.getAudioDeleteConfirmaion()}
                            <div className="audio-toolbar-header">{(this.hasAudio()) ? S.getLocaleText("flashCardView.editAudioLabel") : S.getLocaleText("flashCardView.addAudioLabel")}</div>
                            <div className="audio-toolbar-content">
                                <span className=""><AppIcon iconCls="icon-audio" /></span>
                                <span className="audio-file-info">
                                    <span>
                                        {((this.getAudioItem() && this.getAudioItem().getItemContent()) || {}).filename}
                                    </span>
                                    <span className="duration">{ this.getAudioPlaybackDuration() }</span>
                                </span>
                                <AppButton
                                    buttonIconCls={
                                        this.isTextToSpeechAudio(this.getAudioItem())
                                            ? "icon-edit"
                                            : "icon-reupload"
                                    }
                                    buttonCls="button-reupload"
                                    clickHandler={this.reuploadAudio}/>
                                <AppButton
                                    buttonIconCls="icon-trash"
                                    buttonCls="button-trash"
                                    clickHandler={this.showAudioDeletionConfirmation}/>
                            </div>
                        </div>
                        :
                        <div className="flashcard-page-audio-toolbar-container">
                            {this.getAudioFileNotSupportedMessage()}
                            <div className="audio-toolbar-header">Add Audio</div>
                            <div className="audio-picker">
                                {this.getAudioButtons()}

                            </div>
                        </div>
                )
        )
    },

    getAudioButtons: function(){
        var audioButtons = [
            <div key={"uploadAudio"}>
                <AppButton
                    buttonIconCls="icon-audio"
                    buttonCls="button-reupload"
                    clickHandler={this.triggerAudioFileSelection} />
                <span>{S.getLocaleText("flashCardView.uploadAudioLabel")}</span>
            </div>,
            <div key={"recordAudio"}>
                <AppButton
                    buttonIconCls="icon-mic-new"
                    buttonCls="button-reupload"
                    clickHandler={this.triggerRecordAudioSelection} />
                <span>{S.getLocaleText("flashCardView.audioRecorderTitle")}</span>
            </div>,
        ];
        if(this.props.user.isTextToSpeechFeatureAvailable()){
            audioButtons.push(
                <div key={"convertTextToAudio"}>
                    <AppButton
                        buttonIconCls="icon-mic-new"
                        buttonCls="button-reupload"
                        clickHandler={this.triggerTextToAudioSelection} />
                    <span>{S.getLocaleText("flashCardView.convertTextTtoAudioLabel")}</span>
                </div>
            );
        }
        return audioButtons;
    },

    getLinearGradient: function(color){
        //check if color is rgb or hex format
        if(color.match('#[0-9A-Fa-f]{6}') !== null){
            color = this.getRGBFromHex(color);
        }
        var regExp = /\(([^)]+)\)/;
        var matches = regExp.exec(color);
        if(!matches){ return color; }
        var rgbValues = matches[1];
        return "linear-gradient(to bottom, rgb({0}), rgba({1}, .8))".format(rgbValues, rgbValues);
    },

    getRGBFromHex: function(hexColor){
        var result = /^#?([a-f\d]{2})([a-f\d]{2})([a-f\d]{2})$/i.exec(hexColor);
        return result ? "rgb({0}, {1}, {2})".format(
            parseInt(result[1], 16),
            parseInt(result[2], 16),
            parseInt(result[3], 16)
        ) : null;
    },

    getAlert: function(){
        var toRender = '';
        var cls = '';
        var me = this;
        var autohide = true;
        if(!this.props.isLearner) return (null);
        switch (this.state.alertType) {
            case ALERT_TYPES.TIMED_QUIZ:
                var duration = this.props.flashCardPage.pageMetaData.questionConfig.getDuration();
                var minutes = Math.floor(duration / 60);
                var seconds = duration % 60;
                var time = "{0} {1}".format(
                    minutes > 0 ? "{0} minute{1}".format(minutes, minutes > 1 ? "s" : "") : "",
                    seconds > 0 ? "{0} second{1}".format(seconds, seconds > 1 ? "s" : "") : ""
                );
                toRender = [
                    <span>{S.getLocaleText("flashCardView.quizCardLabel")}</span>,
                    <img src="Images/flashcard/timer.svg"/>,
                    <span>{S.getLocaleText("flashCardView.timeRemainingLabel").format(time)}</span>,
                    <AppButton buttonLabel="common.start" clickHandler={this.hideAlert}/>
                ];
                autohide = false;
                break;
            case ALERT_TYPES.CORRECT_ANSWER:
                toRender = [
                    <img src="Images/flashcard/accomplishment.svg"/>,
                    <span>{S.getLocaleText("flashCardView.correctAnswerTitle")}</span>,
                    <span>{S.getLocaleText("flashCardView.correctAnswerDesc")}</span>
                ];
                cls='correct-answer';
                break;
            case ALERT_TYPES.WRONG_ANSWER:
                toRender = [
                    <img src="Images/flashcard/disappointment.svg"/>,
                    <span>{S.getLocaleText("flashCardView.wrongAnswerTitle")}</span>,
                    <span>{S.getLocaleText("flashCardView.wrongAnswerDesc")}</span>
                ];
                cls='wrong-answer';
                break;
            case ALERT_TYPES.TIMED_OUT:
                toRender = [
                    <img src="Images/flashcard/disappointment.svg"/>,
                    <span>{S.getLocaleText("flashCardView.timedOutTitle")}</span>,
                    <span>{S.getLocaleText("flashCardView.timedOutDesc")}</span>
                ];
                cls='wrong-answer';
                break;
            case ALERT_TYPES.REATTEMPT_QUIZ:
                toRender = [
                    <img src="Images/flashcard/disappointment.svg"/>,
                    <span>{S.getLocaleText("flashCardView.anotherTryConfirmationMsg")}</span>,
                    <AppButton buttonLabel="common.yesButton" clickHandler={this.reattemptQuiz}/>,
                    <AppButton buttonLabel="common.noButton"
                               buttonCls="cancellation"
                               clickHandler={this.checkAndHideAlert}/>
                ];
                autohide = false;
                break;
            default:
                break;
        }

        if(autohide && this.state.showAlert){
            setTimeout(function() {
                var node = document.querySelector('.page_{0} .question-container'.format(me.props.flashCardPage.pageId))
                if(node && me.props.isPageActive){
                    node.scrollIntoView({behavior: "smooth", block: 'nearest'});
                }
                me.hideAlert();
            }, 2000);
        }
        return (
            <div className={"alert-overlay {0}".format(this.state.showAlert ? "" : "fade-out" )}>
                <div className={"alert-wrapper {0}".format(cls)}>
                    {toRender}
                </div>
            </div>
        );
    },

    checkAndHideAlert () {
        let pastAttemptsCount = this.props.flashCardPage.pageMetaData.questionResponse?.getTotalAttempts() - 1;
        let attemptCount = this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount() - pastAttemptsCount;
        if (attemptCount > 0) {
            for (let index = 0; index < attemptCount; index++) {
                this.props.flashCardPage.pageMetaData.questionResponse.performReattempt();
            }
        }
        this.hideAlert(true);
    },

    reattemptQuiz: function(){
        this.props.flashCardPage.pageMetaData.questionResponse.performReattempt();
        var matchOptions = this.getShuffledMatchOptions();
        this.setState({
            showAlert: false,
            userSelectedOption: [],
            matchSources: matchOptions.matchSources,
            matchTargets: matchOptions.matchTargets
        });
    },

    hideAlert: function(isSubmit = false){
        this.setState({
            showAlert: false,
            quizReattemptCount: this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount() + 1
        }, () => {
            isSubmit && this.submitQuestionResponse();
        })
    },

    getExplanation: function(){
        var pageMetaData = this.props.flashCardPage.pageMetaData;
        var questionConfig = pageMetaData.questionConfig;
        var questionResponse = pageMetaData.questionResponse;
        if( this.state.showAlert ||
            !this.props.isLearner ||
            !pageMetaData.isQuiz() ||
            !questionConfig.hasExplanation() ||
            !questionResponse.isAnswered()){
            return (null);
        }

        var bgColor = this.props.themeBackgroundColor || 'white';
        var color = this.props.themeColor || 'black';

        return (
            <div className={"explanation-container {0}".format(this.state.isExplanationExpanded ? "expand" : "")}>
                <div className={"explanation-overlay"}></div>
                <div className="content-wrapper">
                    <div className="header" onClick={this.toggleExplanation}
                         style={{
                             background: (this.props.isLearner && this.props.previewLayout === "fixed") ? color : bgColor,
                             color: (this.props.isLearner && this.props.previewLayout === "fixed") ? bgColor: color
                         }}>{
                        this.state.isExplanationExpanded
                            ? S.getLocaleText("flashCardView.hideExplanationLabel")
                            : S.getLocaleText("flashCardView.viewExplanationLabel")
                    }</div>
                    <div className="content-container">
                        <Scrollbars>
                            <div className="content" dangerouslySetInnerHTML={{__html : questionConfig.getExplanation()}}>
                            </div>
                        </Scrollbars>
                    </div>
                </div>
            </div>
        );
    },

    toggleExplanation: function(){
        this.setState({
            isExplanationExpanded: !this.state.isExplanationExpanded
        })
    },

    setBackgroundGradientDirection: function(direction){
        this.state.activeItem.setBackgroundGradientDirection(direction);
        this.setState({});
    },

    handleOpacityChange: function(value){
        value = isNaN(value) ? this.state.activeItem.getBackgroundOpacity() : value;
        this.state.activeItem.setBackgroundOpacity(value);
        this.setState({});
    },

    handleBackgroundOpacityChange: function(complete, value){
        complete = complete || false;
        value = isNaN(value) ? this.props.flashCardPage.pageMetaData.getBackgroundOpacity() : value;
        this.props.flashCardPage.pageMetaData.setBackgroundOpacity(value);
        this.setState({
            isBGOpacityChangeInProgress: !complete
        });
    },

    getQuizTimer: function(){
        var pageMetaData = this.props.flashCardPage.pageMetaData;
        var questionConfig = pageMetaData.questionConfig;
        // if(!pageMetaData.questionResponse){
        //     pageMetaData.setQuestionResponse({});
        // }
        var questionResponse = pageMetaData.questionResponse;
        //return if not learner
        //or if quiz is not mandatory
        //or if quiz is answered
        if(!this.props.isLearner
            || this.state.showAlert
            || !pageMetaData.isQuiz()
            || !questionResponse
            || (questionConfig.getDuration() === 0 && !questionResponse.isAnswered())
        ){
            return '';
        }
        if(!this.props.isPageActive || questionResponse.isAnswered()){
            return "";
        }
        return <SkilltronUI.util.CountDownTimer ref="countDownTimer" ctrCls="quiz-view-timer"
                                                countDownDuration={questionConfig.getDuration() * 1000}
                                                onCountDownComplete={this.setQuestionUnanswered}
                                                renderer={this.getTimerRender}/>
    },

    getQuizResultInfoSection: function(){
        var msg = '';
        var cls = '';
        var questionConfig = this.props.flashCardPage.pageMetaData.questionConfig;
        var questionResponse = this.props.flashCardPage.pageMetaData.questionResponse;
        var correctOption = this.props.flashCardPage.pageMetaData.getCorrectOption().map(this.getOptionsAlphaNumbering).sort().join(', ');
        var selectedOption = questionResponse.getAnswer().map(this.getOptionsAlphaNumbering).sort().join(', ');
        var answerMsg = S.getLocaleText("flashCardView.rightAnswerMsg").format(correctOption);
        let reattemptCount = this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount();
        let haveAttempt = reattemptCount > 0 && this.state.quizReattemptCount <= reattemptCount;
        if(questionResponse.isTimedOut()){
            msg = S.getLocaleText("flashCardView.timedOutTitle");
            cls = "wrong-answer";
        } else {
            if(questionResponse.isCorrect){
                msg = S.getLocaleText("flashCardView.correctAnswerMsg");
                cls = "correct-answer";
            }else{
                msg = S.getLocaleText("flashCardView.yourAnsertWrongMsg").format(selectedOption);
                cls = "wrong-answer";
                if(questionConfig.getIsMatchOptions()){
                    msg = S.getLocaleText("flashCardView.wrongAnswerMsg");
                }
            }
        }
        if(questionConfig.getIsMatchOptions()){
            answerMsg = S.getLocaleText("flashCardView.righAnswerBelowMsg")
        }
        return (
            <div className={"quiz-result-alert {0}".format(cls)}>
                <div className="result-indicator-icon">
                    <img src="Images/flashcard/hand.png" />
                </div>
                <div className="result-info">
                    <span>{msg}</span>
                    {(!haveAttempt || questionResponse.isCorrect) && <span>{answerMsg}</span>}
                </div>
            </div>
        );
    },

    getOptionsAlphaNumbering: function(option){
        var allOptions = Object.keys(
            this.props.flashCardPage.pageItems.reduce(function (r, a) {
                if(a.itemContent.group === 'question'){ return r };
                r[a.itemContent.group] = r[a.itemContent.group] || [];
                r[a.itemContent.group].push(a);
                return r;
            }, {})
        );
        var index = allOptions.indexOf(option);
        if(index === -1) {return;}
        var alphCount = 26;
        var optionAlphaString = '';
        if(index === 0) return 'A';
        while (index >= 0) {
            optionAlphaString = String.fromCharCode('A'.charCodeAt() + (index % alphCount)) + optionAlphaString;
            index = Math.floor(index / alphCount) - 1;
        }
        return optionAlphaString;
    },

    getTimerRender: function(cfg){
        //return the html to render
        cfg = cfg || {
            countDownDuration: 1,
            remainingDuration: 0
        }
        var bgColor = this.props.themeBackgroundColor || 'white';
        var color = this.props.themeColor || 'black';
        var progress = (cfg.countDownDuration - cfg.remainingDuration) / (cfg.countDownDuration || 1);
        var radius = 26;
        var cirucmference = 2 * Math.PI * radius;
        var strokeWidth = 4;
        var offsetCircumference = (1 - progress) * cirucmference;

        return (
            <div className="quiz-timer-container" style={{backgroundColor: color}}>
                <svg width={2 * radius} height={2 * radius} viewBox={"0 0 {0} {1}".format((radius * 2) + strokeWidth, (radius * 2) + strokeWidth)}>
                    <circle cx={radius + (strokeWidth / 2)} cy={radius + (strokeWidth / 2)} r={radius}
                            fill="none"
                            stroke={bgColor} strokeWidth={strokeWidth}
                            strokeDasharray={cirucmference}
                            strokeDashoffset={offsetCircumference}/>
                </svg>
                <span className="formatted-time" style={{color: bgColor}}>
                    {
                        cfg.remainingDuration === 0 ?
                            'Missed'
                            : Date.formatToTimeString(cfg.remainingDuration)}
                </span>
            </div>
        )
    },

    setQuestionUnanswered: function(){
        /**
         * if any options is selected by the user
         * then mark that as the user choice
         * if not then mark the response as timedout
         * */
        var userSelection = this.state.userSelectedOption;
        var isTimedOut = false;
        let reattemptCount = this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount();
        let haveAttempt = reattemptCount > 0 && this.state.quizReattemptCount < reattemptCount;

        if(this.props.flashCardPage.pageMetaData.questionConfig.getIsMatchOptions()){
            userSelection = this.state.matchTargets;
            if(userSelection.filter(function(arr){ return arr.length < 2; }).length > 0){
                isTimedOut = true;
                this.props.flashCardPage.pageMetaData.questionResponse.markAsTimedOut();
            }
        } else if(userSelection.length === 0){
            isTimedOut = true;
            this.props.flashCardPage.pageMetaData.questionResponse.markAsTimedOut();
        }
        this.props.onQuestionSubmit(this.props.flashCardPage, userSelection);
        this.setState({
            showAlert: true,
            quizReattemptCount: this.state.quizReattemptCount + 1,
            alertType: isTimedOut
                ? (haveAttempt ? ALERT_TYPES.REATTEMPT_QUIZ : ALERT_TYPES.TIMED_OUT)
                : (this.props.flashCardPage.pageMetaData.questionResponse.isCorrect
                    ? ALERT_TYPES.CORRECT_ANSWER
                    : ALERT_TYPES.WRONG_ANSWER)
        });
    },

    setQuizScore: function(event){
        this.props.flashCardPage.pageMetaData.questionConfig.setScore(event.target.value);
        this.setState({});
    },
    validateQuizScore: function(){
        var score = parseFloat(this.props.flashCardPage.pageMetaData.questionConfig.getScore() || 0);
        this.props.flashCardPage.pageMetaData.questionConfig.setScore(isNaN(score) ? 0 : score);
        this.setState({});
    },

    setReattemptCount: function(event){
        this.props.flashCardPage.pageMetaData.questionConfig.setReattemptCount(event.target.value);
        this.setState({});
    },
    validateReattemptCount: function(){
        var count = parseFloat(this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount() || 0);
        this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount(isNaN(count) ? 0 : count);
        this.setState({});
    },

    setQuizNegativeScore: function(event){
        this.props.flashCardPage.pageMetaData.questionConfig.setNegativeScore(event.target.value);
        this.setState({});
    },

    validateQuizNegativeScore: function(event){
        var score = -1 * Math.abs(parseFloat(this.props.flashCardPage.pageMetaData.questionConfig.getNegativeScore() || 0));
        this.props.flashCardPage.pageMetaData.questionConfig.setNegativeScore(isNaN(score) ? 0 : score);
        this.setState({});
    },

    setQuizDuration: function(event){
        this.props.flashCardPage.pageMetaData.questionConfig.setDuration(event.target.value);
        this.setState({});
    },

    validateQuizDuration: function(){
        var duration = Math.max(Math.min(parseFloat(this.props.flashCardPage.pageMetaData.questionConfig.getDuration() || 0), 3599), 0);
        this.props.flashCardPage.pageMetaData.questionConfig.setDuration(isNaN(duration) ? 0 : duration);
        this.setState({});
    },

    toggleQuizMandatory: function(){
        var isMandatory = this.props.flashCardPage.pageMetaData.questionConfig.getIsMandatory();
        this.props.flashCardPage.pageMetaData.questionConfig.setIsMandatory(!isMandatory);
        this.setState({});
    },

    toggleQuizMultiChoice: function(){
        var isMultiChoice = !this.props.flashCardPage.pageMetaData.questionConfig.getIsMultiChoice();
        this.props
            .flashCardPage
            .pageMetaData
            .questionConfig
            .setQuestionType(
                isMultiChoice
                    ? Skilltron.model.flashcard.FlashcardQuestion.Types.MULTI_CHOICE
                    : Skilltron.model.flashcard.FlashcardQuestion.Types.SINGLE_CHOICE
            );
        this.setState({});
    },

    getBackgroundPicker: function(){
        var pageMetaData = this.props.flashCardPage.pageMetaData;
        var pageBackgroundImage = "url('" + pageMetaData.getBackgroundUrl() + "')";
        return (
            <div className="flashcard-page-background-picker-container">
                <div className="background-picker-title">{S.getLocaleText("flashCardView.chooseBackgroundLabel")}</div>
                { pageMetaData.getBackgroundUrl() == '' ?
                    <div className="background-picker empty-data"
                         onClick={this.state.isFileNotSupported ? Utils.emptyFn : this.selectPageBackgroundImage}>
                        {this.displayFileNotSupportedMessage()}
                        <AppIcon iconCls="icon-reupload" />
                        <div className="background-picker-placeholdertext">{S.getLocaleText("flashCardView.uploadImageLabel")}</div>
                    </div>
                    :
                    <div className="background-picker">
                        {this.displayFileNotSupportedMessage()}
                        {this.renderRemovePageBackgroundImage()}
                        <div className="background-preview-container">
                            <div className="background-preview" style={{ backgroundImage: pageBackgroundImage }}></div>
                            <AppButton  buttonCls="button-reupload"
                                        buttonIconCls="icon-reupload"
                                        clickHandler={this.selectPageBackgroundImage}/>
                            <AppButton
                                buttonIconCls="icon-trash"
                                buttonCls="button-trash"
                                clickHandler={this.renderPageBackgroundImageOverlay}/>
                        </div>
                        <div className="slider-container">
                            <div>{S.getLocaleText("flashCardView.opacityLabel")} </div>
                            <RangeSlider
                                min={5}
                                max={100}
                                value={this.props.flashCardPage.pageMetaData.getBackgroundOpacity()}
                                onChange={this.handleBackgroundOpacityChange.bind(this, false)}
                                onChangeComplete={this.handleBackgroundOpacityChange.bind(this, true)}
                            />
                            <span>{this.props.flashCardPage.pageMetaData.getBackgroundOpacity()}</span>
                        </div>
                    </div>
                }
            </div>
        );
    },

    addItemToFlashCard: function (e, itemType) {
        var pageItem = this.props.flashCardPage;
        var latestItemAdded = pageItem.insertPageItem(itemType);

        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            autoTriggerFileSelector: itemType == Skilltron.model.flashcard.FlashcardPageItem.TYPE.VIDEO ||
            itemType == Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE
        }, function () {
            this.onSelectCurrentItem(latestItemAdded);
            this.setState({
                autoTriggerFileSelector: false
            }, function(){
                var node = document
                    .getElementsByClassName('flashcard-page edit')[this.props.activePageIndex]
                    .querySelectorAll('.item-collection-scrollbar > div:first-child')[0];
                node.scrollTop = node.scrollHeight;
            });
        });
    },

    showFetchingMessage: function () {
        return (
            <div/>
        );
    },

    getAudioFileNotSupportedMessage: function () {
        var toRender = "";
        if (this.state.isAudioFileNotSupported) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.fileNotSupported")}</div>
                        <AppButton buttonLabel="common.okayButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.removeAudioFileErrorMessage}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    removeFileErrorMessage:function () {
        this.setState({isFileNotSupported: false});
    },

    showData: function () {
        return this.getPageRender();
    },

    getAudioDeleteConfirmaion: function(){
        var toRender = "";
        if (this.state.audioDeleteConfirmationVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.removeItemConfirmationText")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.deleteAudioItem}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelAudioDeletion}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    showAudioDeletionConfirmation: function(){
        this.setState({
            audioDeleteConfirmationVisible: true
        });
    },

    cancelAudioDeletion: function(){
        this.setState({
            audioDeleteConfirmationVisible: false
        });
    },

    triggerAudioFileSelection: function(){
        var fileSelector  = new Skilltron.ui.file.LocalFileSelector(
            {
                allowedFileTypes:["mp3"],
                onFileSelectChange: this.onAudioSelected,
                onFileSelectionFailed:this.onAudioFileFailed
            }
        );
        fileSelector.openFileBrowser();
        this.setState({fileSelector: fileSelector});
    },

    getAudioPlaybackDuration: function(){
        if(!this.getAudioItem()){
            return 0;
        }
        var totalDuration = (this.getAudioItem().getItemContent() || {}).duration || 0;
        var playingDuration = this.state.audioPlayingDuration || 0;
        if(totalDuration == 0 && this.audioPlayer){
            totalDuration = this.audioPlayer.duration();
        }
        return "{0} / {1}".format(this.tommss(playingDuration), this.tommss(totalDuration));
    },

    tommss: function(seconds){
        seconds = seconds || 0;
        var padZero = function(num, digits){
            digits = (digits || 2) - num.toString().length;
            while (digits-- > 0) {
                num = "0" + num;
            }
            return num;
        };
        return "{0}:{1}".format(padZero(Math.floor(seconds / 60)), padZero(Math.ceil(seconds % 60)));
    },

    onAudioFileFailed: function(){
        this.setState({isAudioFileNotSupported: true});
    },

    removeAudioFileErrorMessage: function(){
        this.setState({isAudioFileNotSupported: false});
    },

    deleteAudioItem: function(){
        var audioPlayer = this.audioPlayer;
        if(audioPlayer){
            audioPlayer.unload();
            this.audioPlayer = null;
            this.setState({
                totalDuration: 0,
                audioPlayingDuration: 0,
                audioDeleteConfirmationVisible: false
            })
        }else{
            this.setState({
                audioDeleteConfirmationVisible: false
            })
        }
        this.deleteItemFromPage(this.getAudioItem());
    },

    reuploadAudio: function(){
        var audioItem = this.getAudioItem();
        if(this.isTextToSpeechAudio(audioItem)){
            this.triggerTextToAudioSelection();
        } else if (this.isRecordedAudio(audioItem)){
            this.triggerRecordAudioSelection();
        } else {
            this.triggerAudioFileSelection();
        }
    },

    triggerRecordAudioSelection: function(){
        this.audioPlayer && this.audioPlayer.pause();
        this.props.onRecordAudioClick();
    },

    triggerTextToAudioSelection: function(){
        this.audioPlayer && this.audioPlayer.pause();
        this.props.onConvertTextToSpeechClick();
    },

    isTextToSpeechAudio: function(audioItem){
        return (((audioItem && audioItem.getItemContent()) || {}).text || '').length > 0;
    },

    isRecordedAudio: function(audioItem){
        return (((audioItem && audioItem.getItemContent()) || {}).isRecorded || false) === true;
    },

    onAudioSelected: function(){
        var me = this;
        var filename = this.state.fileSelector.getFileName();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveAudioInProgress")});
        var fileUploadOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
            headers:[{ name: "FlashCardActivityId", value: me.props.activityId }],
            fileObj: this.state.fileSelector.getFile(),
            callback: function (uploadResponse) {
                if(!me.hasAudio()){
                    me.addItemToFlashCard(null, Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO);
                }
                //check for previous audioplayer
                if(!!me.state.audioPlayer){
                    me.state.audioPlayer.unload();
                }
                // uploadResponse is a stringified
                var resultString = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var result = JSON.parse(JSON.parse(resultString));
                var publicProfile = {"url": result.url, "consumableUrl": result.consumableUrl};
                me.getAudioItem().setAudioUrl(publicProfile);

                clearInterval(me.state.repeatHandler);
                var audioPlayer = new Howl({
                    src: [me.getAudioItem().getAudioUrl()],
                    autoplay: me.props.isPageActive && (!me.props.isLearner || me.state.loaded)
                })
                audioPlayer.once('load', function(){
                    me.getAudioItem().setItemContent({
                        duration: Math.round(audioPlayer.duration() * 10) / 10,
                        filename: filename
                    });
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.audioPlayer = audioPlayer;
                    me.setState({},function () {
                        this.bindAudioEvents(audioPlayer);
                    })

                });
                me.props.updateUploadedFiles(publicProfile.url, me.state.fileSelector.getFile());
            }
        });
        fileUploadOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },

    selectPageBackgroundImage: function() {
        var fileSelector  = new Skilltron.ui.file.LocalFileSelector(
            {
                allowedFileTypes:["jpeg","jpg","png"],
                onFileSelectChange: this.onImageSelected,
                onFileSelectionFailed: this.onFileFailed
            }
        );
        fileSelector.openFileBrowser();
        this.setState({
            fileSelector: fileSelector
        });
    },

    renderPageBackgroundImageOverlay: function() {
        this.setState({
            isPageBackgroundImageOverlayVisible: true
        });
    },

    renderRemovePageBackgroundImage: function() {
        var toRender = "";
        if (this.state.isPageBackgroundImageOverlayVisible) {
            toRender = (<SkilltronUI.util.LocalizedOverlay>
                <div className="module-buttons-container">
                    <div className="heading-text">{S.getLocaleText("flashCardView.clearBackgroundConfirmation")}</div>
                    <AppButton buttonLabel="common.yesButton"
                               buttonCls="text-uppercase action"
                               buttonIconCls="icon-okay"
                               clickHandler={this.removePageBackgroundImage}/>
                    <AppButton buttonLabel="common.noButton"
                               buttonCls="text-uppercase secondary-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.cancelRemovePageBackgroundImage}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    removePageBackgroundImage: function() {
        this.props.flashCardPage.pageMetaData.clearBackgroundUrl();
        this.props.flashCardPage.pageItems.forEach(function(item){
            item.setBackgroundOpacity(0);
        });
        this.setState({
            isPageBackgroundImageOverlayVisible: false,
            pageBackgroundImage: ""
        });
    },

    cancelRemovePageBackgroundImage: function() {
        this.setState({
            isPageBackgroundImageOverlayVisible: false
        });
    },

    onImageSelected: function(){
        var imageUrl = URL.createObjectURL(this.state.fileSelector.getFile());
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveImageInProgress")});
        var fileUploadOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
            headers:[{ name: "FlashCardActivityId", value: this.props.activityId }],
            fileObj: this.state.fileSelector.getFile(),
            callback: function (uploadResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var resultString = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var result = JSON.parse(JSON.parse(resultString));
                me.props.flashCardPage.pageMetaData.setBackgroundUrl({
                    url: result.url,
                    consumableUrl: result.consumableUrl
                });
                me.props.onItemUpdate();
                me.setState({
                    pageBackgroundImage: "url('" + result.consumableUrl + "')"
                });
                me.props.updateUploadedFiles(result.url, me.state.fileSelector.getFile())
            }
        });
        fileUploadOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },

    onFileFailed: function(){
        this.setState({isFileNotSupported: true});
    },

    displayFileNotSupportedMessage: function () {
        var toRender = "";
        if (this.state.isFileNotSupported) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.fileNotSupported")}</div>
                        <AppButton buttonLabel="common.okayButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.removeFileErrorMessage}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    renderDeletionOverlay:function(){
        var toRender = "";
        if (this.props.isDeletionOverlayVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.removePageConfirmationText")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.props.deleteCurrentPage}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.props.cancelDeletion}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    renderEmptyMessage: function(){
        var nonAudioItems = this.props.flashCardPage.pageItems.filter(function(item){
            return !item.isAudio();
        });
        if(this.props.canEdit && nonAudioItems.length === 0){
            var color = "black";
            if(this.props.previewLayout === "fixed") {
                color = Skilltron.model.flashcard.FlashcardPage.getFontColor(this.props.themeBackgroundColor,this.props.themeColor);
            } else {
                color = this.props.themeColor
            }
            return (
                <div className={"flashcard-empty-msg-container {0}".format(this.state.isBGOpacityChangeInProgress ? "fade-out" : "")}
                     style={{color: color}}>
                    <AppIcon iconCls="icon-image-item" iconColor={color}/>
                    <p>{S.getLocaleText("flashCardView.drogDropTemplateMsg")}</p>
                </div>
            );
        }
        return (null);
    },

    renderPageOverrideOverlay: function(){
        var toRender = "";
        if (this.props.isPageOverrideVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.overrideContentConfirmation")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.props.overridePage}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.props.cancelPageOverride}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    onSelectOption: function (optionKey, flag) {
        if(this.props.isLearner || !this.props.canEdit){
            //do nothing
        }else{
            this.props.flashCardPage.pageMetaData.setCorrectOption(optionKey, !flag);
            this.setState({});
        }
    },

    deleteOption: function (pageItems, deletedOption, alternateOption, e) {
        var correctOption = this.props.flashCardPage.pageMetaData.getCorrectOption();
        if(correctOption.indexOf(deletedOption) > -1){
            this.props.flashCardPage.pageMetaData.setCorrectOption(deletedOption, false);
        }
        if(this.props.flashCardPage.pageMetaData.getCorrectOption().length === 0){
            this.props.flashCardPage.pageMetaData.setCorrectOption(alternateOption, true);
        }
        this.props.onItemDeletion(this.props.flashCardPage.pageId, pageItems);
    },

    addNewAnswer: function () {
        var flashcardConfig = this.props.user.getFlashcardConfiguration();
        var me = this;
        var pageId = this.props.flashCardPage.pageId;
        var template = flashcardConfig.quizTemplates.filter(function (template) {
            if(typeof template.templateType !== 'undefined') {
                return template.templateId === me.props.flashCardPage.pageMetaData.getTemplateId() && template.templateType === 'quiz';
            }
        });
        var optionsTemplate = template[0].optionsTemplate;
        var maxOptionNumber = this.props.flashCardPage.pageItems.reduce(function(previous, current){
            return Math.max(previous, parseInt((current.itemContent.group.match(/option(\d+)/) || [])[1] || 0));
        }, 0);
        var group = "option{0}".format(maxOptionNumber + 1);
        for(var i = 0; i < optionsTemplate.length; i ++) {
            var pageItem = optionsTemplate[i];
            pageItem.pageItemId = new Date().valueOf() + i;
            pageItem.itemSequence = this.props.flashCardPage.pageItems.length + i;
            var itemContent = JSON.parse(pageItem.itemContent);
            itemContent.group = group;
            pageItem.itemContent = JSON.stringify(itemContent);
            pageItem = new Skilltron.model.flashcard.FlashcardPageItem(pageItem);
            this.props.addNewAnswer(this.props.flashCardPage.pageId, pageItem, function(){
                var lastOptionEl = document.querySelector('.page_{0} .answer-container:last-child'.format(pageId));
                if(lastOptionEl){
                    lastOptionEl.scrollIntoView({behavior: "smooth", block: 'nearest'});
                }
            });
        }
    },

    getPageItem: function(pageItem, useTheme){
        useTheme = typeof useTheme === "undefined" || useTheme;
        var isPageItemActive = (this.props.activeItem) ? this.props.activeItem.pageItemId === pageItem.pageItemId : false;

        return <SkilltronUI.view.FlashcardPageItemViewV2
            ref={"pageItem_{0}".format(pageItem.pageItemId)}
            flashcardPageItem={pageItem}
            user={this.props.user}
            onSelection={this.onSelectCurrentItem}
            onDeletion={this.deleteItemFromPage}
            isLearner={this.props.isLearner}
            isActive={isPageItemActive}
            isPageActive={this.props.isPageActive}
            activityId={this.props.activityId}
            key={pageItem.pageItemId}
            activePageIndex={this.props.activePageIndex}
            theme={this.props.theme}
            canEdit={this.props.canEdit}
            onItemUpdate={this.props.onItemUpdate}
            themeBackgroundColor={this.props.themeBackgroundColor}
            previewLayout={this.props.previewLayout}
            themeColor={this.props.themeColor}
            autoTriggerFileSelector={this.state.autoTriggerFileSelector}
            audioPlayer={ pageItem.isAudio() ? this.audioPlayer : null }
            isTemplate={(this.props.flashCardPage.pageMetaData.getTemplateId() !== '') ? true : false}
            onLoadComplete={this.props.isLearner ? this.onPageItemLoaded : Utils.emptyFn}
            activity={this.props.activity}
            editImage={this.props.editImage}
            updateUploadedFiles={this.props.updateUploadedFiles}
            onResumeVideo={this.onResumeVideo} 
            isPauseFlowPlayer={this.props.isPauseFlowPlayer}
            />
    },

    onResumeVideo () {
        if (!!this.audioPlayer && this.audioPlayer.playing()) {
            this.audioPlayer.pause();
        }
    },

    onPageItemLoaded: function(){
        if(this.state.loaded){
            return;
        }
        var loaded = this.state.loaded;
        var pageId = this.props.flashCardPage.pageId
        var me = this;
        if(!pageLoadState[pageId]){
            pageLoadState[pageId] = {
                itemsLoadedCount: 0
            };
        }
        pageLoadState[pageId]['itemsLoadedCount'] += 1;
        if(pageLoadState[pageId]['itemsLoadedCount'] === this.props.flashCardPage.pageItems.length){
            setTimeout(function(){
                me.setState({
                    loaded: true
                }, function(){
                    if(this.audioPlayer && !this.audioPlayer.playing() && this.props.isLearner && this.props?.isPageActive && !this.props?.isPauseAudioPlayer){
                        this.audioPlayer.play();
                    }
                });
            }, 300)
        }
        this.setState({
            loadedItemsCount: pageLoadState[pageId]['itemsLoadedCount']
        });
    },

    onSelectCurrentItem: function(activeItem, callback){
        this.props.onSelectCurrentItem(activeItem, callback);
        this.setState({
            activeItem: activeItem
        });
    },

    getNonAudioFlashcardPageItems: function(){
        if(this.props.isQuizTemplate){
            return this.getQuestionRender();
        }
        var pageItemsToRender = this.props.flashCardPage.pageItems.filter(function(item){
            return !item.isAudio();
        });
        var pageItemsUI = pageItemsToRender.map(function(item) { return this.getPageItem(item); }, this);
        if(pageItemsToRender.length === 1
            && !pageItemsToRender[0].isVertical()
            && !this.props.flashCardPage.pageMetaData.contentAlignment
        ){
            return (
                <div className="single-item-wrapper">
                    {pageItemsUI}
                </div>
            );
        }
        return pageItemsUI;
    },

    getQuestionRender: function(){
        var toRender = '';
        var questions = [], answers = [], submitButton = '';
        var pageId = this.props.flashCardPage.pageId;
        var pageItems = this.props.flashCardPage.pageItems;
        var selectedOptions = this.props.flashCardPage.pageMetaData.getCorrectOption();
        var isMultiChoice = this.props.flashCardPage.pageMetaData.questionConfig.getIsMultiChoice();
        var isMatchOptions = this.props.flashCardPage.pageMetaData.questionConfig.getIsMatchOptions();
        if(this.props.isLearner && !this.props.flashCardPage.pageMetaData.questionResponse){
            this.props.flashCardPage.pageMetaData.setQuestionResponse({});
        }
        if(pageItems.length === 0) {
            return (null);
        }

        pageItemsGroups = pageItems.reduce(function (r, a) {
            r[a.itemContent.group] = r[a.itemContent.group] || [];
            r[a.itemContent.group].push(a);
            return r;
        }, {});

        var allOptions = Object.keys(pageItemsGroups);
        groupedPageItems = Object.keys(pageItemsGroups).map(function(pageItem) {
            return pageItemsGroups[pageItem];
        });

        var isCorrectOptionInList = groupedPageItems.filter(function(groupItems){
            var item = groupItems[0];
            if(selectedOptions.indexOf(item.itemContent.group) > -1){
                return true;
            }
            return false;
        }).length > 0;
        if(!isCorrectOptionInList){
            selectedOptions = [groupedPageItems[1][0].itemContent.group];
            this.props.flashCardPage.pageMetaData.setCorrectOption(selectedOptions[0], true);
        }

        groupedPageItems.forEach(function(pageItems, i) {
            if(i === 0) {
                questions = pageItems.map(function(item){ return this.getPageItem(item); }, this).concat(questions);
            } else {
                if(isMatchOptions && this.props.isLearner &&
                    !this.props.flashCardPage.pageMetaData.questionResponse.isAnswered()){
                    return;
                }
                var answer = [];
                var optionKey = pageItems[0].itemContent.group;
                var deleteButton = '';
                if(groupedPageItems.length > 3 && !this.props.isLearner && this.props.canEdit) {
                    var otherOptions = allOptions.filter(function(k){ return k !== optionKey && /option(\d+)/g.test(k); });
                    deleteButton = (
                        <AppButton  buttonCls={"icon-delete secondary-button"}
                                    clickHandler={this.deleteOption.bind(null, pageItems, optionKey, otherOptions[0])} />
                    );
                }
                answer = pageItems.map(function(item){
                    return this.getPageItem(item, false);
                }, this);

                var isChecked = selectedOptions.indexOf(optionKey) > -1;
                var optionButton = "";
                var optionClickHandler = Utils.emptyFn;
                var ansContainerCls = "";
                if(!isMatchOptions){
                    if(this.props.isLearner){
                        var isAnswered = this.props.flashCardPage.pageMetaData.questionResponse.isAnswered();
                        var userAnswer = isAnswered ? this.props.flashCardPage.pageMetaData.questionResponse.getAnswer() : this.state.userSelectedOption
                        var isChecked = (userAnswer.indexOf(optionKey) > -1) || (isAnswered && selectedOptions.indexOf(optionKey) > -1);
                        let reattemptCount = this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount();
                        let haveAttempt = reattemptCount > 0 && this.state.quizReattemptCount <= reattemptCount;
                        let questionResponse = this.props.flashCardPage.pageMetaData.questionResponse;
                        //show correct answer only on submission
                        var isCorrect = isChecked && (!isAnswered || selectedOptions.indexOf(optionKey) > -1);
                        optionButton = (
                            isAnswered
                                ? <span className="alpa-numbering">({this.getOptionsAlphaNumbering(optionKey)})</span>
                                : <SkilltronUI.util.Checkbox
                                    disabled={isAnswered}
                                    checked={isChecked}
                                    cls={"flashcard-answer-button {0}".format(
                                        isMultiChoice ? "" : "round-checkbox"
                                    )} />
                        );
                        optionClickHandler = this.onLearnerOptionSelect.bind(null, optionKey);
                        ansContainerCls += isAnswered
                            ? (
                                !isChecked
                                    ? ""
                                    : (
                                        isCorrect
                                            ? ((haveAttempt && !questionResponse.isCorrect) ? "" : "correct")
                                            : "wrong"
                                    )
                            )
                            : "";
                    }else{
                        optionButton = (
                            <SkilltronUI.util.Checkbox
                                disabled={isAnswered}
                                checked={isChecked}
                                cls={"flashcard-answer-button {0}".format(
                                    isMultiChoice ? "" : "round-checkbox"
                                )}
                                onCheckboxChange={this.onSelectOption.bind(null, optionKey)} />
                        );
                    }
                } else {
                    ansContainerCls += "match-options";
                }
                var answerWithAlphabetNumbering = <span className="answer-with-alph-numbering">
                    <span className="alpa-numbering">({this.getOptionsAlphaNumbering(optionKey)})</span>{answer}
                </span>;
                answers.push(
                    <div className={"answer-container {0}".format(ansContainerCls)} onClickCapture={optionClickHandler}>
                        {optionButton}
                        {!isAnswered && !isMatchOptions ? answerWithAlphabetNumbering : answer}
                        {deleteButton}
                    </div>
                );
            }
        }, this);

        if(isMatchOptions && this.props.isLearner &&
            !this.props.flashCardPage.pageMetaData.questionResponse.isAnswered()){
            answers = this.getMatchUIForLearner();
        }

        if(this.props.isLearner) {
            if(!this.props.flashCardPage.pageMetaData.questionResponse){
                this.props.flashCardPage.pageMetaData.setQuestionResponse({});
            }
            this.addButtonThemeStyle();
            var isAnswered = this.props.flashCardPage.pageMetaData.questionResponse.isAnswered();
            var isSubmitEnabled = this.state.userSelectedOption.length > 0;
            if(isMatchOptions){
                isSubmitEnabled = this.isMatchCompleted();
            }
            submitButton = isAnswered ? "" : (
                <div className="submit-button-container">
                    <AppButton  buttonCls="submit-response action"
                                disabled={!isSubmitEnabled}
                                buttonLabel={S.getLocaleText("common.submit")}
                                clickHandler={this.submitQuestionResponse}/>
                </div>
            );
        }

        toRender = (
            <div className={"question-answer-container {0}".format(this.props.isLearner ? "animate" : "")}>
                <div className="question-container"
                     style={{
                         backgroundColor: (this.props.previewLayout === "fixed") ? this.props.themeColor : this.props.themeBackgroundColor,
                         color: (this.props.previewLayout === "fixed") ? this.props.themeBackgroundColor : this.props.themeColor,
                     }}>
                    {questions}
                </div>
                {
                    this.props.isLearner && this.props.flashCardPage.pageMetaData.questionResponse.isAnswered()
                        ? this.getQuizResultInfoSection()
                        : (null)
                }
                {answers}
                {submitButton}
            </div>
        );

        return toRender;
    },

    isMatchCompleted: function(){
        return this.state.matchSources.filter(function(sources){return sources.length > 0;}).length === 0;
    },

    shuffle: function(array) {
        var len = array.length, t, i;
        while (len) {
            i = Math.floor(Math.random() * len--);
            t = array[len];
            array[len] = array[i];
            array[i] = t;
        }
        return array;
    },

    getMatchUIForLearner: function(){
        var matchSources = this.state.matchSources;
        var matchTargets = this.state.matchTargets;
        var isSourceItem = function(item){return item.itemContent.matchEntityType === 'source';};
        var isTargetItem = function(item){return item.itemContent.matchEntityType === 'target';};
        var me = this;
        return (
            <div className="answer-container match-options">
                {
                    matchSources.map(function(sources, i){
                        var targets = matchTargets[i];
                        var isSourceMapped = sources.length === 0;
                        var isTargetMapped = targets.length > 1;
                        var handleDragStart = function(index, isTarget){
                            return function(e){
                                e.currentTarget.classList.add('dragging');
                                e.dataTransfer.setData('index', index);
                                e.dataTransfer.setData('isTarget', isTarget);
                            }
                        };
                        var removeDragIndicator = function(e){
                            e.currentTarget.classList.remove('dragging');
                        };
                        var handleDrop = function(index, canDrop, isDropTarget){
                            return function(e){
                                e.currentTarget.classList.remove('dragover');
                                if(canDrop){
                                    e.preventDefault();
                                    var sources = me.state.matchSources;
                                    var targets = me.state.matchTargets;
                                    var tmp;
                                    var draggingIndex = parseInt(e.dataTransfer.getData('index'));
                                    var isDraggingTarget = e.dataTransfer.getData('isTarget') === "true";
                                    if(isDropTarget){
                                        var tmp = (isDraggingTarget ? targets : sources)[draggingIndex].pop();
                                        targets[index] = targets[index].concat(tmp);
                                    }else{
                                        var tmp = (isDraggingTarget ? targets : sources)[draggingIndex].filter(isSourceItem);
                                        (isDraggingTarget ? targets : sources)[draggingIndex] = (isDraggingTarget ? targets : sources)[draggingIndex].filter(isTargetItem);
                                        sources[index] = sources[index].concat(tmp);
                                    }
                                    me.setState({
                                        matchSources: sources,
                                        matchTargets: targets
                                    }, function(){
                                        if(this.isMatchCompleted()){
                                            var pageId = this.props.flashCardPage.pageId;
                                            var submitBtn = document.querySelector('.page_{0} .submit-button-container'.format(pageId));
                                            if(submitBtn){
                                                submitBtn.scrollIntoView({behavior: "smooth", block: 'nearest'});
                                            }
                                        }
                                    });
                                }
                            };
                        }
                        var handleDragOver = function(canDrop){
                            return function(e){
                                if(canDrop){
                                    e.preventDefault();
                                    e.currentTarget.classList.add('dragover');
                                    e.currentTarget.scrollIntoView({behavior: "smooth", block: 'nearest'});
                                }
                            };
                        }
                        var handleDragLeave= function(e){
                            e.currentTarget.classList.remove('dragover');
                        };
                        return (
                            <div className="match-row-wrapper">
                                <div className={"match-source-container {0}".format(isSourceMapped ? "empty" : "")}
                                     onDragOver={handleDragOver(isSourceMapped)}
                                     onDragLeave={handleDragLeave}
                                     onDrop={handleDrop(i, isSourceMapped, false)}>
                                    <div className="match-source-content"
                                         draggable={!isSourceMapped}
                                         onDragStart={handleDragStart(i, false)}
                                         onDragEnd={removeDragIndicator}>
                                        {
                                            sources.map(function(pageItem){
                                                return this.getPageItem(pageItem, false);
                                            }, this)
                                        }
                                    </div>
                                </div>
                                <div className={"match-target-container {0}".format(isTargetMapped ? "mapped" : "")}
                                     onDragOver={handleDragOver(!isTargetMapped)}
                                     onDragLeave={handleDragLeave}
                                     onDrop={handleDrop(i, !isTargetMapped, true)}>
                                    {
                                        [
                                            isTargetMapped
                                                ?  <div className="match-source-content"
                                                        draggable={isTargetMapped}
                                                        onDragStart={handleDragStart(i, true)}
                                                        onDragEnd={removeDragIndicator}>
                                                    {
                                                        targets.filter(isSourceItem).map(function(pageItem){
                                                            return this.getPageItem(pageItem, false);
                                                        }, this)
                                                    }
                                                </div>
                                                : (null),
                                            <div className="match-target-content">
                                                {
                                                    targets.filter(isTargetItem).map(function(pageItem){
                                                        return this.getPageItem(pageItem, false);
                                                    }, this)
                                                }
                                            </div>
                                        ]
                                    }
                                </div>
                            </div>
                        );
                    }, this)
                }
            </div>
        );
    },

    addButtonThemeStyle: function(){
        var style = document.getElementById('flashcard_inline_theme_styles');
        if(!style){
            style = document.createElement('style');
            style.id = 'flashcard_inline_theme_styles';
            document.body.appendChild(style);
        }
        var bgColor = this.props.themeBackgroundColor;
        var color = this.props.themeColor;
        var css = [
            '.flashcard_themed_button{ background-color: {0} !important; color: {1} !important; border: solid 1px {2} !important; }'.format(bgColor, color, color),
            '.flashcard_themed_button:hover{background-color: {0} !important; color: {0} !important; border: solid 1px {1} !important;}'.format(color, bgColor, bgColor)
        ].join(' ');
        if (style.styleSheet) {
            style.styleSheet.cssText = css;
        } else {
            style.textContent = css;
        }
    },

    onLearnerOptionSelect: function(optionKey){
        var userSelection = this.state.userSelectedOption;
        if(!this.props.flashCardPage.pageMetaData.questionConfig.getIsMultiChoice()){
            userSelection = [optionKey];
        } else if(userSelection.indexOf(optionKey) > -1){
            userSelection = userSelection.filter(function(opt){return opt !== optionKey;});
        }else{
            userSelection = userSelection.concat(optionKey);
        }
        this.setState({
            userSelectedOption: userSelection
        });
    },

    getAddAnswerButton: function(){
        if(this.props.isQuizTemplate && !this.props.isLearner && this.props.canEdit){
            return (
                <AppButton buttonCls="add-new-answer" buttonIconCls="icon-add2" clickHandler={this.addNewAnswer} />
            );
        }
        return '';
    },

    submitQuestionResponse: function(){
        var userAnswer = this.state.userSelectedOption;
        if(this.props.flashCardPage.pageMetaData.questionConfig.getIsMatchOptions()){
            userAnswer = this.state.matchTargets;
        }
        this.props.onQuestionSubmit(this.props.flashCardPage, userAnswer);
        let reattemptCount = this.props.flashCardPage.pageMetaData.questionConfig.getReattemptCount();
        let alertType;
        let attepmtCount = this.state.quizReattemptCount;
        if (this.props.flashCardPage.pageMetaData.questionResponse.isCorrect) {
            alertType = ALERT_TYPES.CORRECT_ANSWER;
            attepmtCount = reattemptCount;
        } else {
            if (reattemptCount > 0 && attepmtCount < reattemptCount) {
                alertType = ALERT_TYPES.REATTEMPT_QUIZ
            } else {
                alertType = ALERT_TYPES.WRONG_ANSWER
            }
        }
        this.setState({
            showAlert: true,
            quizReattemptCount: attepmtCount + 1,
            alertType
        });
    },

    getAudioFlashcardPageItems: function () {
        return this.props.flashCardPage.pageItems.filter(function(item){
            return item.isAudio();
        }).map(this.getPageItem, this);
    },

    deleteItemFromPage: function (pageItem) {
        this.props.onItemDeletion(this.props.flashCardPage.pageId, pageItem);
    },

    removeItemFocus: function () {
        // removing active item
        if (this.props.activeItem) {
            this.props.onSelectCurrentItem(null);
        }
    },

    onSaveOperation: function () {
        this.props.onSaveOperation();
    },

    clearTemplate: function() {
        this.setState({
            isClearTemplateOverlayVisible: true
        });
    },

    renderClearTemplateOverlay: function(){
        var toRender = "";
        if (this.state.isClearTemplateOverlayVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("flashCardView.clearTemplateConfirmation")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.clearTemplateFromPage}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelClearTemplate}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    clearTemplateFromPage: function () {
        this.props.clearTemplateFromPage(this.props.flashCardPage.pageId);
        this.setState({
            isClearTemplateOverlayVisible: false
        });
    },

    cancelClearTemplate: function() {
        this.setState({
            isClearTemplateOverlayVisible: false
        });
    },

});
