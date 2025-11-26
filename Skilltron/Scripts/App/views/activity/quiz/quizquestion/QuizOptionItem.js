Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.OptionItem = React.createClass({
    propTypes: {
        sno: React.PropTypes.number.isRequired,
        tabIndex: React.PropTypes.number,
        text: React.PropTypes.string,
        checkboxVisible: React.PropTypes.bool,
        canCheck: React.PropTypes.bool,
        checked: React.PropTypes.bool,
        canModify: React.PropTypes.bool,
        focused: React.PropTypes.bool,
        allowOptionRemoval: React.PropTypes.bool,
        handleTextChange: React.PropTypes.func,
        handleOptionRemoval: React.PropTypes.func,
        handleOptionChecked: React.PropTypes.func,
        isImageAddable: React.PropTypes.bool,
        isCheckBoxChangeRequired: React.PropTypes.bool,
        inValidateQuiz: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            handleTextChange: Utils.emptyFn,
            handleOptionRemoval: Utils.emptyFn,
            handleOptionChecked: Utils.emptyFn,
            isImageAddable: false,
            isCheckBoxChangeRequired: true,
            inValidateQuiz: Utils.emptyFn
        };
    },

    componentDidMount: function() {
      this.onOptionLoad();
    },

    getInitialState: function () {
        this.editorConfig = {
            height: "auto",
                zIndex: "auto",
                toolbarSticky: false,
                toolbarBottom: false,
                toolbarButtons: this.props.isImageAddable ? ['insertImage'] : [],
                charCounterCount: false,
                imageEditButtons: this.props.isImageAddable ? ['imageRemove'] : [],
                imageInsertButtons: this.props.isImageAddable ? ['imageUpload'] : [],
                quickInsertTags: [],
                key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname),
                imageUploadMethod: "POST",
                imageMaxSize: 5 * 1024 * 1024,
                imageMaxWidth: "100%",
                imageDefaultDisplay: 'inline',
                imageDefaultWidth: "auto",
                imageUploadURL: "",
                imageUploadParam: 'postedFile',
                requestHeaders: {
                "Access-Token": ""
            },
            events: {
                'froalaEditor.image.error': function (e, editor) {
                    var popup = editor.popups.get('image.insert');
                    var layer = popup.find('.fr-image-progress-bar-layer');
                    layer.find('h3').text("Unsopported Image format.Please select a supported image."); // message changed from "Something went wrong"
                }
            }
        }
        return {
            loaded: false
        }
    },

    onOptionTextChange: function (optionText) {
        if(optionText.length==0){
            this.props.inValidateQuiz();
        }
        this.props.handleTextChange(this.props.sno, optionText);
    },

    removeOption: function () {
        this.props.handleOptionRemoval(this.props.sno);
    },

    handleCheckboxChange: function () {
        this.props.handleOptionChecked(this.props.sno);
    },

    render: function () {
        var checkboxCls = "question-item-unit " + (!this.props.checkboxVisible ? " invisible" : "");
        var checkedCls = (this.props.checked) ? "checked" : "";
        var textToRender = this.props.text;
        var isRichText = String.isRichText(textToRender);
        if (isRichText) {
            textToRender = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(textToRender);
            textToRender = Skilltron.model.quiz.QuizQuestion.checkIfCustomTag(textToRender);
        }
        var questionOptionDisplay;

            var readOnlyCls = (!this.props.canModify) ? "read-only-text" : "";
            if (this.props.canModify) {
                this.editorConfig.imageUploadURL = Skilltron.app.AppHelper.getServerUrl("api/documentParser/uploadFroalaFile");
                this.editorConfig.requestHeaders["Access-Token"] = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
                this.editorConfig.placeholderText = S.getLocaleText("quizView.participantView.questionOptionPlaceHolder").format(this.props.sno);

                this.editorConfig.editorClass = readOnlyCls;
                var config = Object.assign({}, this.editorConfig);
                questionOptionDisplay = <FroalaEditor
                    tag='textarea'
                    config={config}
                    key={this.props.sno}
                    ref="buzzPostContentRef"
                    placeholderText={S.getLocaleText("quizView.participantView.questionOptionPlaceHolder").format(this.props.sno)}
                    model={textToRender}
                    onModelChange={this.onOptionTextChange}/>;
            } else {
                if (isRichText) {
                    questionOptionDisplay =
                        <div className="readonly-question-text"
                             dangerouslySetInnerHTML={{__html: textToRender.sanitizeForXSS()}}/>;
                } else {
                    questionOptionDisplay =
                        <div className="readonly-question-text">{textToRender}</div>;
                }
            }
        var cls =readOnlyCls+ (this.state.loaded ? " option-loaded" : "");
            return (
                <div className={"row item-row option-render " + cls}>
                    <SkilltronUI.util.Checkbox cls={checkboxCls}
                                               readonly={!this.props.canCheck}
                                               checked={this.props.checked}
                                               onCheckboxChange={this.handleCheckboxChange}/>
                    <div className="question-item-unit serial-number text-center">
                        {String.fromCharCode(64 + this.props.sno)}
                    </div>
                    <div className={"question-item-unit option-item-text " + checkedCls}
                         onClick={this.props.isCheckBoxChangeRequired?this.handleCheckboxChange:Utils.emptyFn}>
                        {questionOptionDisplay}
                    </div>
                    <AppButton
                        buttonCls={"question-item-unit secondary-button del-btn deletion-icon" + (!this.props.canModify ? " hide" : "")}
                        buttonIconCls="icon-trash" clickHandler={this.removeOption}
                        disabled={!this.props.allowOptionRemoval}/>
                </div>);
        },

    onOptionLoad: function() {
        var me = this;
        setTimeout(function(){ me.setState({ loaded: true }); }, 500);
    }   
});
