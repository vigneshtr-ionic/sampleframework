import { getCertificateError } from "../../helpers/CertificateHelper";
import ShareHelper from '../../helpers/ShareHelper';
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.StudentGradebookCertificate = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        gradeBookId: React.PropTypes.number,
        studentGrade: React.PropTypes.string,
        courseId: React.PropTypes.number,
        onHideCertificate: React.PropTypes.func
    },

    getInitialState: function () {
        return {
            certificateUrl: "",
            imagePath: ""

        }
    },

    getDefaultProps: function () {
        return {
            onHideCertificate: Utils.emptyFn
        };
    },

    componentDidMount: function () {
        this.getCertificate();
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView
                ctrCls="grade-book-view position-relative v-span-viewport-below-top-bar gr-full-width"
                displayMsg="No Certificate available...!"
                displayAddBtn={true}
                onAdd={this.props.onHideCertificate}
                btnLabel={"Go back"}
                btnIconCls={"icon-back"}
                iconCls="icon-manage-activities"/>);
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView
                ctrCls="grade-book-view position-relative v-span-viewport-below-top-bar gr-full-width"
                displayMsg="Fetching your Certificate... Please wait!"
                iconCls="icon-manage-activities"/>);
    },

    showData: function () {
        var shareLinkedInBtn = "";
        if (this.state.imagePath !== "") {
            shareLinkedInBtn = <AppButton buttonLabel="Share on LinkedIn"
                                          clickHandler={this.openLinkedInShareUrl}
                                          buttonCls="save-gradebook"
                                          buttonIconCls="icon-linkedin"/>
        }
        return <div
            className={"search-widget gradebook-student-drilldown position-relative v-span-viewport-below-top-bar gr-full-width"}>
            <div
                className="batch-scores-summary-chart-ctr data-input-form widget-grid-ctr col-md-offset-2 col-md-8">
                <iframe id="certificate-preview" className={"certificate-preview"} key={this.state.certificateUrl}
                        src={this.state.certificateUrl}/>
            </div>
            <div className="button-ctr col-md-offset-2 col-md-8">
                <AppButton buttonLabel="Go back"
                           clickHandler={this.props.onHideCertificate}
                           buttonCls="save-gradebook"
                           buttonIconCls="icon-back"/>
                {shareLinkedInBtn}
            </div>
        </div>;
    },

    openLinkedInShareUrl: function () {
        const imagePath = this.state.imagePath;
        ShareHelper.ShareInLinkedIn(imagePath);
    },

    getCertificate: function () {
        var me = this;
        var gradeObject = {
            gradeBookId: this.props.gradeBookId,
            grade: this.props.studentGrade,
            courseId: this.props.courseId
        };
        var getMyCertificateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/generateCertificateForUser"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(gradeObject),
            suppressEvents: true,
            callback: function (data) {
                if (JSON.parse(data) !== null) {
                    var filePaths = JSON.parse(data);
                    me.setState({
                        certificateUrl: filePaths.pdfPath,
                        imagePath: filePaths.imagePath,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });
        getMyCertificateOperation.submitRequest({
                errorHandler: function (errorCode,errorText,errorMessage) {
                    getCertificateError(errorMessage);
                }
        }
        );
    },

});
