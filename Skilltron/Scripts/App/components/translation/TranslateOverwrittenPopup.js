
import React from "react";
import Accordion from "../Accordion";
import withModal from "../hoc/modal/withModal";

const TranslateOverwrittenPopup= ({alertMessage,fields,onHeaderToggle,onFieldToggle})=> {

    const renderAccordionHeader = (item) =>(
        <div className="accordion-header">
            <div className="accordion-header-text">{item.language}</div>
            <AppIcon iconCls="icon-down-arrow" ctrCls={"accordion-header-icon"}/>
        </div>
        );

    const renderAccordionAddtionalHeaderItem= (item,index) =>{
        let status = item.fields.every(field => field.approve === true);
        return(<SkilltronUI.util.Checkbox 
                disabled={false} cls="enabled-status"
                checked={status}
                onCheckboxChange={()=>onHeaderToggle(index)}/>);
    }

    const renderAccordionBody=(item,mainIndex)=>(
        <div>
            {item.fields?.map((field,index)=>{
                const text = Skilltron.ui.quiz.QuizTranslationHelper.richTextToText(field.value);
                return (<div className="sub-list" key={"sub-list-"+index}>
                    <SkilltronUI.util.Checkbox disabled={false} cls="enabled-status"
                           checked={field.approve}
                           onCheckboxChange={()=>onFieldToggle(mainIndex,index)}/>
                    <div className="sub-list-section">
                        <p>{field.label}</p>
                        <textarea type="textarea" value={text} rows={Math.round(text.length/200)+1} readOnly/>
                        <div dangerouslySetInnerHTML={{ __html: Skilltron.ui.quiz.QuizTranslationHelper.getImgData(field.value)}}>
                        </div>
                    </div>
                </div>)
            })}
        </div>
    );
    const renderBody  = () => (
        <div className="model-body">
            {alertMessage && (<div className="alert-container">
                <AppIcon iconCls="alert-rounded" isNewIcon={true}/>
                <div>{alertMessage}</div>
            </div>)}
            <Accordion accordionList={fields} 
                    renderAccordionHeader={renderAccordionHeader} 
                    renderAccordionAddtionalHeaderItem={renderAccordionAddtionalHeaderItem} 
                    renderAccordionBody={renderAccordionBody}/>
        </div>
    );

    return renderBody();
}

TranslateOverwrittenPopup.propTypes = {
    modalTitle: React.PropTypes.string,
    onOkButtonClick: React.PropTypes.func,
    onCloseButtonClick: React.PropTypes.func,
    renderAdditionalButtons: React.PropTypes.func,
    okButtonLabel: React.PropTypes.string,
    closeButtonLabel: React.PropTypes.string,
    hideDefaultButtons: React.PropTypes.bool,
    onHeaderToggle: React.PropTypes.func,
    onFieldToggle: React.PropTypes.func,
}

TranslateOverwrittenPopup.defaultProps = {
    modalTitle: "",
    alertMessage:null,
    onOkButtonClick: () => {},
    onCloseButtonClick: () => {},
    renderAdditionalButtons: () => {},
    okButtonLabel: "",
    hideDefaultButtons: false,
    closeButtonLabel: "",
    onHeaderToggle: () => {},
    onFieldToggle: () => {},
}

export default withModal(TranslateOverwrittenPopup, "progress-popup-ctr translate");