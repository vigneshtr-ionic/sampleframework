Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");


SkilltronUI.util.ExportButton = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        label: React.PropTypes.string,
        columns:React.PropTypes.array.isRequired,
        rows:React.PropTypes.array.isRequired,
        workSheetName:React.PropTypes.string,
        fileName:React.PropTypes.string
    },

    
        getDefaultProps:function(){
            return {
                ctrCls:"",
                label:"common.exportToExcel",
                workSheetName:"Sheet_1",
                fileName:"Downloaded_File_1"
            }
        },

        getInitialState:function(){
            return {
                isDownloading:false
            }
        },

        onClick:function(){
            this.exportDetailsToExcel();
        },

        exportDetailsToExcel: function () {
            this.setState({isDownloading: true});
    
            var excelColumns = this.props.columns.map(function (column) {
                return {
                    fieldName: column.key,
                    fieldDisplayName: column.name
                }
            });
    
            var excelRows = this.props.rows;
            
            var me=this;
        
            var exportRequest = {
                excelFields: excelColumns,
                data: excelRows,
                workSheetName: me.props.workSheetName
            };
    
            var me = this;
            var exportRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(exportRequest),
                callback: function (data) {
                    var fileData = [data];
                    var fileName = "{0}.xlsx".format(me.props.fileName);
                    Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                    me.setState({isDownloading: false});
                }
            });
            exportRequest.submitRequest({responseType: "arraybuffer"});
        },

        render:function(){
        
            return(
                <AppButton buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
            buttonCls={this.props.ctrCls}
                               clickHandler={this.onClick} buttonIconCls="icon-download"
                               disabled={this.state.isDownloading}/>
            );
            
        }

})