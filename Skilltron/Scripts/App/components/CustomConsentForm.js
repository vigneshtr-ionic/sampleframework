import DisprzDialogBox from "./disprz-components/DialogBox/DisprzDialogBox";
import DisprzTextField from "./disprz-components/TextField/DisprzTextField";
import DisprzLabel from "./disprz-components/Label/DisprzLabel";
import DisprzSnackbar from "./disprz-components/SnackBar/DisprzSnackbar";
import { getTeacherFormFieldConfig } from "../helpers/CustomConsentForm/CustomFormField";

const CustomConsentForm = React.createClass({
    getInitialState: function () {
        this.formFieldsConfig = getTeacherFormFieldConfig(S.getLocaleText);
       
        var initialFormData = {};
        this.formFieldsConfig .forEach(function (field) {
            initialFormData[field.name] = "";
        });
        
        return {
            errors: {},
            showErrors: false,
            isSubmitting: false,
            toastMessage: '',
            snackbarType: 'success',
            formData: initialFormData 
        };
    },

    handleChange: function (e) {
        var field = e.target.name;
        var value = e.target.value;
        var errors = Object.assign({}, this.state.errors);
        if (errors[field]) {
            delete errors[field];
        }

        this.setState({
            formData: {
                ...this.state.formData,
                [field]: value
            },
            errors: errors,
        });
    },

    validateAndPreparePayload: function () {
        var errors = {};
        var isValid = true;
        var processedFormData = {};

        this.formFieldsConfig.forEach(function (field) {
            var fieldValue = this.state.formData[field.name] || "";
            
            if (field.isRequired && fieldValue.trim() === "") {
                errors[field.name] = S.getLocaleText("customConsentForm.fieldIsRequired").format(field.label);
                isValid = false;
            }
            
            if (field.maxLength && fieldValue.length != field.maxLength) {
                errors[field.name] = S.getLocaleText("customConsentForm.maxCharacters").format(field.label,field.maxLength);
                isValid = false;
            }
             processedFormData[field.name] = fieldValue;
            
        }, this);

        this.setState({
            errors: errors,
            showErrors: !isValid,
        });

        return {
            isValid: isValid,
            formData: processedFormData
        };
    },

    renderFormFields: function () {
        var self = this;
        return (
            <div>
                {this.formFieldsConfig.map(function (field) {
                    var hasError =
                        self.state.showErrors && self.state.errors[field.name];
                    return (
                        <div className="custom-consent-form-content" key={field.name}>
                            <DisprzLabel
                                text={`${field.label}:`}
                                uniqueId={1756720794751}
                                isRequired={field.isRequired}
                            />
                            <DisprzTextField
                                key={field.name}
                                type={field.type}
                                label=""
                                name={field.name}
                                value={self.state.formData[field.name]}  
                                onChange={self.handleChange}
                                isRequired={field.isRequired}
                                placeholder={field.placeholder}
                                errorMessage={
                                    hasError
                                        ? self.state.errors[field.name]
                                        : ""
                                }
                                uniqueId={`${field.name}-1755794712383`}
                            />
                        </div>
                    );

                }, this)}
            </div>
        );
    },

    handleOk: function () {
        
        var result = this.validateAndPreparePayload();
        
        if (result.isValid) {
            this.setState({ isSubmitting: true });
            
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("customConsentForm.submitting") 
            });

            result.formData.moduleId = this.props.moduleId;
            
            var submitConsentFormOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getClientImplementationServiceApiUrl("api/honda/consent/submit-custom-form"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                suppressEvents:true,
                parameterString: JSON.stringify(result.formData),
                 headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
                callback: (response) => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    this.setState({ isSubmitting: false });      
                    if (this.props.onAgree) {
                        this.showSnackbar(S.getLocaleText("customConsentForm.successMessage"),'success');
                        this.props.onAgree();
                    }
                }
            });

            submitConsentFormOperation.submitRequest(
                           {
                errorHandler: (errorCode, errorText, errorMessage) => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    this.showSnackbar(S.getLocaleText("customConsentForm.errorMessage"),'error');
                    this.setState({ isSubmitting: false }); 
                }
            }
            );
        }
    },
     showSnackbar: function (toastMessage,snackbarType='success') {
        if (toastMessage) {
            this.setState({
                toastMessage: toastMessage,
                snackbarType:snackbarType
            }, () => {
                if (this.snackbarRef) {
                    this.snackbarRef.show();
                }
            });
        }
    },
    renderSnackbar: function () {
        return (
            <DisprzSnackbar
                snackbarRef={(element) => this.snackbarRef = element}
                uniqueId={170002571228}
                message={this.state.toastMessage}
                canShowDismiss={false}
                duration={5000}
                type={this.state.snackbarType}
                ctrCls={"custom-consent-form-snackbar"}
            />
        );
    },

    render: function () {
        return (
            <div>
            <DisprzDialogBox
                bodyCtrCls="custom-consent-form-body"
                uniqueId={1697720513621}
                title={S.getLocaleText("customConsentForm.title")}
                canShowCloseButton={false}
                canShowOkButton={true}
                onOkButtonClick={this.handleOk}
                isVisible={this.props.isVisible}
                onDismissDialogBox={this.props.handleClose}
                data-dz-unique-id="consent-form-dialog"
                isDismissable={true}
                ctrCls="custom-consent-form-container"
               okButtonLabel={S.getLocaleText("common.submit")}
               isDisabledOkButton={this.state.isSubmitting}
            >
                {this.renderFormFields()}
            </DisprzDialogBox>
            {this.renderSnackbar()}
            </div>
        );
    },
});

export default CustomConsentForm;
