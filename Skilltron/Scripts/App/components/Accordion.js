import React from "react";

const Accordion = (props) =>{

    const defaultRenderAccordionHeader = ({header},index) =>(
            <div className="accordion-header">
                <div className="accordion-header-text">{header}</div>
                <AppIcon iconCls="icon-down-arrow" ctrCls={"accordion-header-icon"}/>
            </div>);

    const defaultRenderAccordionBody = ({bodyText},index) =>(
            <div className="accordion-body-text">{bodyText}</div>
    );

    const {accordionList,
        renderAccordionHeader = defaultRenderAccordionHeader,
        renderAccordionBody = defaultRenderAccordionBody,
        renderAccordionAddtionalHeaderItem = null } = props;

    return(
        <div className="accordion">
            <Scrollbars>
            {accordionList.map((item,index)=>(
                <div className="accordion-item" key={"accordion-item-"+index}>
                    {renderAccordionAddtionalHeaderItem && (
                        <div className="accordion-additional-header">
                            {renderAccordionAddtionalHeaderItem(item,index)}
                        </div>) }
                    <input className="check hidden" type="checkbox" name={"accordion-check"} id={"check-item-"+index}/>
                    <label htmlFor={"check-item-"+index} >
                        { renderAccordionHeader(item,index) }
                    </label>
                    <div className="accordion-body">
                        { renderAccordionBody(item,index) }
                    </div>
                </div>
            ))}
            </Scrollbars>
        </div>
    );
}

export default Accordion;