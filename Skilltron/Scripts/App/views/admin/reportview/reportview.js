import { reactToMessage } from "../../../helpers/PostMessageHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ReportView = React.createClass({

    propTypes: {
        pageUrl: React.PropTypes.string.isRequired,
        user: React.PropTypes.object,
        reportConfiguration:React.PropTypes.object,
        onMessageReceivedFromMfe: React.PropTypes.func,
        navigateToAdminLanding : React.PropTypes.func,
        ctrCls:React.PropTypes.string,
        additionalReportData:React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            reportConfiguration:{},
            onMessageReceivedFromMfe: Utils.emptyFn,
            navigateToAdminLanding : Utils.emptyFn,
            ctrCls: ""
        };
    },

    render: function () {
        const isFullScreen = new Set(['collectionReport', 'downloadablereport', 'reportHub']).has(this.props.reportConfiguration.reportId);
        return (
            <SkilltronUI.view.admin.ExternalPageView
                ctrCls={`report-ctr ${this.props.ctrCls} ${isFullScreen ? "full-screen" : ""}`}
                key={this.props.reportConfiguration.reportId}
                toHandleReportDownload={true}
                pageUrl={this.props.pageUrl}
                user={this.props.user}
                ref={"reportView"}
                onMessageReceive={(data)=>reactToMessage(data, this.refs.reportView, this.props)}/>);
    }
});
