import React from 'react';
import NSFWReportTypes from '../../../model/enum/NSFWReportTypes';

let reasons = [
	{
		reasonId: NSFWReportTypes.INAPPROPRIATE,
		reasonTitle: S.getLocaleText("nsfwReportContent.inappropriate")
	},
	{
		reasonId: NSFWReportTypes.DISCRIMINATORY,
		reasonTitle: S.getLocaleText("nsfwReportContent.discriminatory")
	},
	{
		reasonId: NSFWReportTypes.INACCURATE,
		reasonTitle: S.getLocaleText("nsfwReportContent.inaccurate")
	},
	{
		reasonId: NSFWReportTypes.TECHNICAL_ISSUES,
		reasonTitle: S.getLocaleText("nsfwReportContent.technicalIssues")
	},
	{
		reasonId: NSFWReportTypes.OTHER,
		reasonTitle: S.getLocaleText("nsfwReportContent.other")
	}
];

class ReportContent extends React.Component {

	constructor(props) {
		super(props);
		this.state = {
			selectedReason: -1,
			customReason: '',
			loading: false,
			alreadyReported: false,
			isEntityMarkAsValid: false
		}
	}

	maxCharCount = 120;

	componentDidMount() {
		this.getInitialReportDetail(this.props.entityId);
	}

	getInitialReportDetail = (entityId) => {

		this.setState({
			loading: true,
		});

		// change API endpoint based on entity type later on
		const url = `v1/api/nsfw-entities/artifacts/${entityId}/report-status`;

		var checkPreviousReportOperation = new Heuristix.AjaxCaller({
			serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(url),
			callType: Heuristix.AjaxCaller.MethodTypes.GET,
			headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
			callback: function (responseText) {
				const response = JSON.parse(responseText);
				this.setState({
					alreadyReported: response.learnerReportStatus !== "NOT_REPORTED",
					isEntityMarkAsValid: response.learnerReportStatus === "VALID",
					loading: false,
				});
			}.bind(this)
		});

		checkPreviousReportOperation.submitRequest();
	}

	postReport = (e) => {
		this.setState({
			loading: true,
		});

		let reportBody = {
			entityId: this.props.entityId,
			entityType: this.props.entityType,
			reasonType: this.state.selectedReason,
			description: this.state.customReason,
		};

		// make api call and manage toast and close the popoup
		var postReportOperation = new Heuristix.AjaxCaller({

			serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl("v1/api/nsfw-entities"),
			callType: Heuristix.AjaxCaller.MethodTypes.POST,
			headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
			parameterString: JSON.stringify(reportBody),
			callback: function () {
				// content reported successfully
				this.setState({
					loading: false,
				});

				this.props.toggleShowReportContent(e);
				this.props.toggleShowToast();
				this.props.onSubmit(this.state.selectedReason);
			}.bind(this)
		});

		postReportOperation.submitRequest({
			errorHandler: function (status, statusText, responseText) {
				this.setState({
					loading: false,
				});
				// error occured while submitting report
				this.props.toggleShowReportContent(e);
				this.props.toggleShowToast(true); // show error toast
				this.props.onSubmit(this.state.selectedReason);
			}.bind(this)
		});
	}

	handleReasonChange = function (e, reasonId) {
		e.stopPropagation();
		this.setState(() => (
			{
				selectedReason: reasonId,
			}
		));
	}

	isDisabled = function () {
		return (this.state.selectedReason === -1) ||
			(this.state.selectedReason === NSFWReportTypes.OTHER && this.state.customReason.trim().length === 0);
	}

	renderLoader = function() {
		return this.state.loading === true && (
			<div className='loading-report'
			>
				<div className="loading-spinner" />
			</div>
		);
	}

	renderWarningMessageForReportReason = function() {
		if(this.state.selectedReason === -1) {
			return;
		}

		const isInappropriateReasonSelected = this.state.selectedReason === NSFWReportTypes.INAPPROPRIATE;
		
		return (
			<div className='action-warning-message'>
				<AppIcon ctrCls={"warning-icon"} iconCls={"warning-icon"} isNewIcon={true}/>
				<span>
					{S.getLocaleText(`nsfwReportContent.${isInappropriateReasonSelected ? "reportActionRemovesContent" : "reportActionByAdmin"}`)}
				</span>
			</div>
		);
	}

	renderCreateReport = function() {
		return this.state.loading === false && this.state.alreadyReported === false && (
			<div className="popup-content"
			>
				<div
					className="close-report-button"
					onClick={(e) => {
						e.stopPropagation();
						this.props.toggleShowReportContent(e);
					}}
				>
					<img className="" src="Images/nsfwReport/close.svg"
						height={20} width={20}
					/>
				</div>
				<div
					className='report-header'
				>
					<strong>{S.getLocaleText("nsfwReportContent.miscellaneous.reportContentHeader")}</strong>
				</div>
				<div
					className='report-title'
				>
					<strong>{S.getLocaleText("nsfwReportContent.miscellaneous.reportContentTitle")}</strong>
				</div>
				<form
					className='report-form'
				>
					{reasons.map(
						(reason) => {
							return (
								<div key={reason.reasonId}>
									<input
										type="radio"
										id={reason.reasonId}
										name="reportReason"
										value={reason.reasonTitle}
										checked={this.state.selectedReason === reason.reasonId}
										onChange={(e) => this.handleReasonChange(e, reason.reasonId)}
									/>
									<label className='reason-label' htmlFor={reason.reasonId}>{reason.reasonTitle}</label>
								</div>)
						})}

					<div className='form-textarea-container' >
						<textarea
							className='form-textarea'
							rows={4}
							maxLength={this.maxCharCount}
							placeholder={S.getLocaleText("nsfwReportContent.miscellaneous.additionalInfo")}
							value={this.state.customReason}
							onChange={(e) => {
								this.setState(
									{
										customReason: e.target.value,
									}
								);
							}
							}
						>
						</textarea>	
						<span className='form-textarea-count' >
							{this.state.customReason.length}/{this.maxCharCount}
						</span>
					</div>

					{this.renderWarningMessageForReportReason()}

					<button
						className={`submit-button  ${this.isDisabled() ? "inactive-btn" : "active-btn"}`
									}
						type="button"
						onClick={this.postReport}
						disabled={this.isDisabled()}
					>
						{S.getLocaleText("nsfwReportContent.miscellaneous.submit")}
					</button>
				</form>
			</div>
		);
	}

	renderAlreadyReported = function() {
		const alreadyReportedText = this.state.isEntityMarkAsValid 
			? S.getLocaleText("nsfwReportContent.miscellaneous.markedAsValid")
			: S.getLocaleText("nsfwReportContent.miscellaneous.alreadyReported");
		return this.state.loading === false && this.state.alreadyReported === true && (
			<div
				className="popup-content"
			>
				<div
					className='close-report-button'
					onClick={(e) => {
						e.stopPropagation();
						this.props.toggleShowReportContent(e);
					}}
				>
					<img className="" src="Images/nsfwReport/close.svg"
						height={20} width={20}
					/>
				</div>
				<div
					className='report-header'
				>
					<strong>{S.getLocaleText("nsfwReportContent.miscellaneous.reportContentHeader")}</strong>
				</div>
				<div style={{
					display: "flex"
				}}>
					<img className="already-reported-image" src="Images/nsfwReport/alreadyReported.gif"
						height={240} width={260}
					/>
				</div>
				<div className='already-reported-footer' >
					<strong>{alreadyReportedText}</strong>
				</div>
				<button
					className='ok-button'
					type="button"
					onClick={(e) => {
						e.stopPropagation();
						this.props.toggleShowReportContent(e);
					}}
				>
					{S.getLocaleText("nsfwReportContent.miscellaneous.ok")}
				</button>
			</div>
		);
	}

	render = function () {
		return (
			<div className="report-content report-popup" onClick={(e) => { e.stopPropagation(); }}>
				<div className="overlay"></div>
				{this.renderLoader()}
				{this.renderCreateReport()}
				{this.renderAlreadyReported()}
			</div>
		)
	}
}

ReportContent.propTypes = {
	toggleShowReportContent: React.PropTypes.func.isRequired,
	entityId: React.PropTypes.func,
	entityType: React.PropTypes.number,
	toggleShowToast: React.PropTypes.func
}

ReportContent.defaultProps = {
}

export default ReportContent;