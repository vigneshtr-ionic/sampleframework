import React from "react";
import withModal from "./hoc/modal/withModal";
import TranslationApiHelper from "../helpers/TranslationApiHelper";

class AutoTranslateModal extends React.Component {
    constructor(props) {
        super(props);
        this.state = {
            progressPercentage: 0,
            translatedContent: {},
            abortList: []
        }
    }

    componentDidMount = () => {
        const {targetLanguages, onTranslationComplete, hideCompletion} = this.props;
        for (let languageIndex = 0; languageIndex < targetLanguages.length; languageIndex++) {
            const skilltronLangCode = TranslationApiHelper.getTranslationLanguageCodeForSkilltron(targetLanguages[languageIndex]);
            this.handleTargetLanguagesForAutoTranslate(targetLanguages[languageIndex]).then(data => {
                const isCompleted= (Object.keys(this.state.translatedContent).length + 1) === targetLanguages.length;
                const abortList = isCompleted ? [] : this.state.abortList;
                const progressPercentage = isCompleted && !hideCompletion ? 100 : this.state.progressPercentage;
                this.setState({
                    translatedContent: {
                        ...this.state.translatedContent,
                        [skilltronLangCode] : data
                    },
                    abortList,
                    progressPercentage
                }, () => {
                    if (isCompleted) {
                        setTimeout(()=>{
                            onTranslationComplete(this.state.translatedContent);
                        },500)
                    }
                })
            })
        }
    }

    componentWillUnmount(){
        this.state.abortList.forEach(abort=>abort());
    }

    handleTargetLanguagesForAutoTranslate = (language) => {
        const {contentForTranslate, sourceLanguage, targetLanguages} = this.props;
        let me=this;
        let updateProgressPercentage=(noOfSplit)=>{
            let percentage = Math.floor(me.state.progressPercentage+(100/(noOfSplit*targetLanguages.length)));
            if( percentage < 100){
                me.setState({
                    progressPercentage: percentage
                })
            }
        }
        return new Promise((resolve, reject) => {
            let newAbort=TranslationApiHelper.translateContent(contentForTranslate, sourceLanguage, language,resolve,updateProgressPercentage);
            let newAbortList = [...this.state.abortList];
            newAbort.forEach(abort=>newAbortList.push(abort));
            this.setState({
                abortList:newAbortList
            })
        })
    }

    renderProgressBar = () => {
        return <div className="progress-popup-bar">
            <p className="progress-percentage">{"{0}%".format(this.state.progressPercentage)} </p>
            <SkilltronUI.view.HomeActivityCompletionProgressBar
                    identifier = {"progressBar"}
                    completionCount={this.state.progressPercentage || 0.1}
                    totalCount={100}/>
        </div>
    }

    renderBody = () => {
        return <div className="progress-popup-body">
            <div className="center-image">
                <img src={this.props.imageSource} className={"progress-img"} />
            </div>
            <div>
                <div>
                    <p className="content-text">{
                    this.state.progressPercentage < 100 ? S.getLocaleText("flashCardView.tranlationInProgress") : S.getLocaleText("flashCardView.tranlationCompleted")
                    }</p>
                    {this.state.progressPercentage === 100 && 
                        <AppIcon
                            iconCls={'icon-success-tick'}
                            isNewIcon={true}
                        />}
                </div>
                {this.state.progressPercentage < 100 && this.renderProgressBar()}
            </div>
        </div>
    }

    render() {
        return this.renderBody();
    }
}

AutoTranslateModal.propTypes = {
    modalTitle: React.PropTypes.string,
    imageSource: React.PropTypes.string, 
    contentText: React.PropTypes.string,
    onOkButtonClick: React.PropTypes.func,
    onCloseButtonClick: React.PropTypes.func,
    renderAdditionalButtons: React.PropTypes.func,
    okButtonLabel: React.PropTypes.string,
    closeButtonLabel: React.PropTypes.string,
    hideDefaultButtons: React.PropTypes.bool,
    hideOkButton: React.PropTypes.bool,
    hideCancelButton: React.PropTypes.bool,
    contentForTranslate: React.PropTypes.array,
    sourceLanguage: React.PropTypes.string,
    targetLanguages: React.PropTypes.array,
    onTranslationComplete: React.PropTypes.func,
    hideCompletion: React.PropTypes.bool,
}

AutoTranslateModal.defaultProps = {
    modalTitle: "",
    imageSource: "Images/progressPopup.svg",
    contentText: "",
    onOkButtonClick: Utils.emptyFn,
    onCloseButtonClick: Utils.emptyFn,
    renderAdditionalButtons: Utils.emptyFn,
    okButtonLabel: "",
    hideDefaultButtons: false,
    hideOkButton: false,
    hideCancelButton: false,
    closeButtonLabel: "",
    contentForTranslate: [],
    sourceLanguage: "",
    targetLanguages: [],
    onTranslationComplete: Utils.emptyFn,
    hideCompletion: false,
}

export default withModal(AutoTranslateModal, "progress-popup-ctr");