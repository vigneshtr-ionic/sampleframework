const PaymentAlert = (props) => {

    const hidePaymentAlert = () => {
        Skilltron.app.AppHelper.fire("paymentalert:hide")
    }

    return (<div className={"billing-overlay"}>
        <div className="billing-text">
            <span className="icon-ripple-effect">
                <span className="icon-warning">
                    <AppIcon
                        iconCls="icon-warning-overlay"
                        isNewIcon={true} />
                </span>
            </span>
            <p> {S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.billingText")} 
                <span>{props.paymentDueDate}</span>.  
                {S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.pleaseContactLabel")}
                <a href="mailto:receivables@disprz.com">receivables@disprz.com</a>
                {S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.toBeMoreLabel")}</p>
        </div>
        <span className="icon-billing-close-ctr" onClick={hidePaymentAlert}>
            <AppIcon
                ctrCls="icon-billing-close"
                iconCls="icon-close-delete"
                isNewIcon={false} />
        </span>
    </div>);
}

export default PaymentAlert;