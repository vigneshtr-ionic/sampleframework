Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuestionItem = React.createClass({
    propTypes: {
        sno: React.PropTypes.number.isRequired,
        tabIndex: React.PropTypes.number,
        readonly: React.PropTypes.bool,
        text: React.PropTypes.string,
        handleTextChange: React.PropTypes.func,
        isImageAddable: React.PropTypes.bool
    },
    getDefaultProps: function () {
        return {
            handleTextChange: Utils.emptyFn,
            isImageAddable: false
        };
    },
    getInitialState: function () {
        this.editorConfig= {
            height: "auto",
            zIndex: "auto",
            toolbarSticky: false,
            toolbarBottom: false,
            toolbarButtons: this.props.isImageAddable && !Skilltron.app.NativeAppHelper.isNativeApp()  ? ['insertImage'] : [],
            charCounterCount: false,
            imageEditButtons: this.props.isImageAddable && !Skilltron.app.NativeAppHelper.isNativeApp()  ? ['imageRemove'] : [],
            imageInsertButtons: this.props.isImageAddable && !Skilltron.app.NativeAppHelper.isNativeApp()  ? ['imageUpload'] : [],
            quickInsertTags: [],
            key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname),
            imageUploadMethod: "POST",
            imageMaxSize: 5 * 1024 * 1024,
            imageUploadURL: "",
            imageDefaultDisplay: 'inline',
            imageDefaultWidth: "auto",
            imageUploadParam: 'postedFile',
            requestHeaders: {
                "Access-Token": ""
            },
            events: {
                'froalaEditor.image.error': function (e, editor) {
                    var popup = editor.popups.get('image.insert');
                    var layer = popup.find('.fr-image-progress-bar-layer');
                    layer.find('h3').text(S.getLocaleText("quizView.participantView.unSupportedImageMsg")); // message changed from "Something went wrong"
                }
            }
        }
        return null;
    },
    render: function () {
        var questionTextDisplay;
        var isRichText=String.isRichText(this.props.text);
        var textToRender = this.props.text;
        var readOnlyCls = (this.props.readonly) ? "read-only read-only-text" : "";
        if (!this.props.readonly) {
            this.editorConfig.imageUploadURL = Skilltron.app.AppHelper.getServerUrl("api/documentParser/uploadFroalaFile");
            this.editorConfig.requestHeaders["Access-Token"] = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
            this.editorConfig.htmlAllowedAttrs = ["readonly"];
            this.editorConfig.placeholderText = S.getLocaleText("quizView.participantView.questionItemPlaceholder");


            if (isRichText) {
                textToRender = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(this.props.text);
                textToRender = Skilltron.model.quiz.QuizQuestion.checkIfCustomTag(textToRender);
            }
            this.editorConfig.editorClass = readOnlyCls;

            questionTextDisplay = <FroalaEditor
                tag='textarea'
                config={this.editorConfig}
                ref="buzzPostContentRef"
                model={textToRender}
                onModelChange={this.props.handleTextChange}/>;
        } else {
            if (isRichText) {
                textToRender = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(textToRender);
                questionTextDisplay =
                    <div className="readonly-question-text"
                         dangerouslySetInnerHTML={{__html: textToRender.sanitizeForXSS()}}/>;
            } else {
                questionTextDisplay =
                    <div className="readonly-question-text">{textToRender}</div>;
            }
        }

        return (
            <div className={"row item-row " + readOnlyCls}>
                <AppIcon ctrCls="question-item-unit" iconCls="empty-icon"/>
                <div className="question-item-unit serial-number text-center">{this.props.sno}</div>
                <div className="question-item-unit question-item-text">
                    {questionTextDisplay}
                </div>
            </div>);
    }
});
