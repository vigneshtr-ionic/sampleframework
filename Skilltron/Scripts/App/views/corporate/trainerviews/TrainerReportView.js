import React, { Component } from "react";
import { reactToMessage } from "../../../helpers/PostMessageHelper";

class TrainerReportView extends Component {
    constructor(props) {
        super(props);

        this.state = {
            showLoader: true
        }
    }

    render = () => {
        return (
            <div className="corp-trainer-skills-iframe-container trainer-report">
                <SkilltronUI.view.admin.ExternalPageView
                    ctrCls={"report-ctr"}
                    toHandleReportDownload={true}
                    pageUrl={Skilltron.app.AppHelper.getAnalyticsWebUrl("#/downloadablereport?trainerView=true")}
                    user={this.props.user}
                    ref={"reportView"}
                    onMessageReceive={(data) => reactToMessage(data, this.refs.reportView, this.props)}/>
                <div className={`loading-mask ${this.state.showLoader ? "show" : "hide"}`}>
                    <div className='loader'/>
                    <div className="message">{S.getLocaleText("common.settingThingsUpMessage")}</div>
                </div>
            </div>
        );
    };
}

export default TrainerReportView;