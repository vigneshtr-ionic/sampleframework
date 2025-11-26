import { isEqual } from "lodash";
import DisprzDialogBox from "../../../components/disprz-components/DialogBox/DisprzDialogBox";
import DisprzBanner from "../../../components/disprz-components/Banner/DisprzBanner";
import DisprzSnackbar from "../../../components/disprz-components/SnackBar/DisprzSnackbar";
import DisprzCheckbox from "../../../components/disprz-components/Checkbox/DisprzCheckbox";
import DisprzSearchBar from "../../../components/disprz-components/SearchBar/DisprzSearchBar";
import DisprzPrimaryButton from "../../../components/disprz-components/Button/DisprzPrimaryButton";
import DisprzOutlinedButton from "../../../components/disprz-components/Button/DisprzOutlinedButton";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UdfPreferenceSelectorPopup = React.createClass({

  propTypes: {
    user: React.PropTypes.object,
    isOpen: React.PropTypes.bool,
    udfOptions: React.PropTypes.array,
    selectedUdfOptions: React.PropTypes.array,
    onApply: React.PropTypes.func,
    onCancel: React.PropTypes.func
  },

  getDefaultProps: function () {
    return {
      user: {},
      udfOptions: [],
      selectedUdfOptions: [],
      isOpen: false,
      onApply: function(){},
      onCancel: function(){}
    };
  },

  getInitialState: function () {
    this.snackbarRef = null;
    this.MAX_SELECTION = this.props.user.getPreferredExportUDFLimit();
    this.dragItemIndex = null;
    this.dragOverItemIndex = null;
    return {
      searchTerm: "",
      selectedUDFs: [ ...this.props.selectedUdfOptions ],
      canSaveUdfPreference: true
    };
  },

  updatePreferredExportUdfFields: function(selectedUdfs) {
    var isSelectionChanged = !isEqual(this.props.selectedUdfOptions, selectedUdfs);
    if (!this.state.canSaveUdfPreference || !isSelectionChanged) return;

    var getPreferredExportUdfFieldsOperation = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("users/preferred-export-udf-fields"),
        callType: Heuristix.AjaxCaller.MethodTypes.POST,
        headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
        parameterString: JSON.stringify(selectedUdfs),
        callback: function (response) {
        }
    });
    getPreferredExportUdfFieldsOperation.submitRequest();
  },

  handleCheckboxChange: function(udfId) {
    var selected = [...this.state.selectedUDFs];
    var idx = selected.findIndex(item => item.id === udfId);

    if (this.state.selectedUDFs.length >= this.MAX_SELECTION && idx < 0) {
      this.snackbarRef?.show();
      return;
    }

    if (idx >= 0) {
      selected = selected
        .filter(item => item.id !== udfId)
        .map((item, index) => Object.assign({}, item, { pos: index+1 }));
    } else {
      var nextPos = selected.length + 1;
      selected.push({ id: udfId, pos: nextPos });
    }

    this.setState({ selectedUDFs: selected });
  },

  handleOnDelete: function(udfId) {
    var selected = this.state.selectedUDFs
      .filter(item => item.id !== udfId)
      .map((item, index) => Object.assign({}, item, { pos: index+1 }));
    this.setState({ selectedUDFs: selected });
  },

  handleApply: function() {
    var me = this;
    this.updatePreferredExportUdfFields(this.state.selectedUDFs);
    this.setState({ searchTerm: "" });
    this.props.onApply(me.state.selectedUDFs);
  },

  onDragStart: function (e, index, itemId) {
    e.stopPropagation();
    this.dragItemIndex = index;
  },

  onDragEnter: function (e, index) {
    this.dragOverItemIndex = index;
  },

  onDrop: function () {
    const items = [...this.state.selectedUDFs];
    const draggedItem = items[this.dragItemIndex];
    items.splice(this.dragItemIndex, 1);
    items.splice(this.dragOverItemIndex, 0, draggedItem);

    // reset refs
    this.dragItemIndex = null;
    this.dragOverItemIndex = null;

    // update pos
    const reordered = items.map((item, idx) => ({ ...item, pos: idx + 1 }));
    this.setState({ selectedUDFs: reordered });
  },

  handleReorder: function(newOrder) {
    const reorderedUDFs = newOrder.map((item, index) => ({
      ...item,
      pos: index + 1
    }));
    this.setState({ selectedUDFs: reorderedUDFs });
  },

  renderAvailableUDFs: function() {
    const filteredOptions = this.props.udfOptions.filter(x =>
      x.label.toLowerCase().includes(this.state.searchTerm.toLowerCase())
    );

    const renderNoResults = () => (
      <div className="udf-no-results">{S.getLocaleText('udfSelectionPopup.noUdfFound')}</div>
    );

    const renderUdfOptions = () =>
      filteredOptions.map(option => (
        <div className="udf-option" key={option.id}>
          <DisprzCheckbox
            ctrCls={"checkbox"}
            key={`udf-${option.id}`}
            isChecked={this.state.selectedUDFs.some(item => item.id === option.id)}
            onChange={() => this.handleCheckboxChange(option.id)}
            label={option.label}
            uniqueId={1666069714065}
          />
        </div>
      ));

    return (
      <div className="available-udf-container">
        <h2 className="udf-title">
          {S.getLocaleText('udfSelectionPopup.availableUdf').format(this.props.udfOptions.length)}
        </h2>
        <DisprzSearchBar
          uniqueId={1675836793818}
          ctrCls={'search-bar'}
          value={this.state.searchTerm}
          placeholder={S.getLocaleText('udfSelectionPopup.searchPlaceholder')}
          onClear={() => this.setState({searchTerm: ''})}
          onChange={e => this.setState({ searchTerm: e.target.value })}
          onSearch={() => {}}
        />
        <div className="scrollbar">
          <div className="udf-options-container">
            {filteredOptions.length === 0
              ? renderNoResults()
              : renderUdfOptions()}
          </div>
        </div>
      </div>
    );
  },

  renderSelectedUDFs: function() {
    return (
        <div className="selected-udf-container">
            <h2 className="udf-title">
                {S.getLocaleText('udfSelectionPopup.selectedUdf')}
                <span className="udf-counter">
                {S.getLocaleText('udfSelectionPopup.selected').format(this.state.selectedUDFs.length, this.MAX_SELECTION)}
                </span>
            </h2>

            <DisprzBanner
                ctrCls="banner"
                title=""
                content={S.getLocaleText('udfSelectionPopup.maxSelectionMessage').format(this.MAX_SELECTION)}
                canShowClose={false}
                uniqueId={1672725513078}
            />

            <div className="scrollbar">
                {this.state.selectedUDFs.length === 0 ? (
                <div className="udf-no-results">
                    {S.getLocaleText('udfSelectionPopup.noUdfSelected')}
                </div>
                ) : (
                <div className="udf-reorder-list">
                  {this.state.selectedUDFs.map((item, index) => {
                    const option = this.props.udfOptions.find(o => o.id === item.id);
                    return (
                      <div
                        className="udf-reorder-item"
                        key={item.id}
                        id={item.id}
                        draggable={true}
                        onDragStart={(e) => this.onDragStart(e, index)}
                        onDragEnter={(e) => this.onDragEnter(e, index)}
                        onDragEnd={this.onDrop}
                        onDragOver={(e) => e.preventDefault()}
                        onMouseDown={(e) => {
                          // if (!e.target.closest(".drag-icon-btn")) {
                          //   e.currentTarget.setAttribute("draggable", false);
                          // }
                          const isHandle = !!e.target.closest('.drag-icon-btn');
                          e.currentTarget.setAttribute('draggable', isHandle ? 'true' : 'false');
                        }}
                        onMouseUp={(e) => {
                          e.currentTarget.setAttribute("draggable", false);
                        }}
                      >
                        <div
                          className="draggable-container"
                        >
                          <AppButton 
                            buttonIconCls="reorder-icon-2" 
                            buttonIconCtrCls="drag-icon" 
                            buttonCls={`drag-icon-btn`} 
                            isNewIcon={true}
                          />
                        </div>
                        <div className={`draggable-container-item`}>
                          <div className="udf-label">{option?.label}</div>
                          <AppButton 
                            buttonIconCls="icon-popup-close"
                            buttonIconCtrCls="delete-icon" 
                            buttonCls={`delete-icon-btn`} 
                            clickHandler={() => this.handleOnDelete(item.id)}
                            isNewIcon={true}
                          />
                        </div>
                      </div>
                    );
                    })}
                </div>
                )}
            </div>
        </div>
    );
  },

  renderFooter: function() {
    return (
      <div className="udf-popup-footer">
        <div className="footer-save-action">
          <DisprzCheckbox
            isChecked={this.state.canSaveUdfPreference}
            onChange={e => this.setState({ canSaveUdfPreference: e.target.checked })}
            uniqueId={1666069714065}
          />
          <div className="save-text">
            {S.getLocaleText('udfSelectionPopup.saveForLaterUse')}
          </div>
        </div>
        <div className="footer-actions">
          <DisprzOutlinedButton
            uniqueId={1695879709999}
            label={S.getLocaleText('common.cancel')}
            onClick={this.props.onCancel}
          />
          <DisprzPrimaryButton
            uniqueId={1676192938347}
            label={S.getLocaleText('common.export')}
            // isDisabled={this.state.selectedUDFs.length === 0}
            onClick={this.handleApply}
          />
        </div>
      </div>
    );
  },

  renderDialogContent: function() {
    return (
        <div className="udf-selection-body">
            <div className="udf-columns">
                {this.renderAvailableUDFs()}
                {this.renderSelectedUDFs()}
            </div>
            {this.renderFooter()}
            <DisprzSnackbar
              snackbarRef={(ele) => this.snackbarRef = ele}
              title={S.getLocaleText('udfSelectionPopup.limitReachedTitle')}
              message={S.getLocaleText('udfSelectionPopup.limitReachedMessage').format(this.MAX_SELECTION)}
              canShowDismiss={true}
              uniqueId={1684215430269}
          />
        </div>
    );
  },

  render: function () {
    return (
        <DisprzDialogBox
            ctrCls="udf-selection-popup"
            bodyCtrCls="udf-selection-container"
            uniqueId={1697720513621}
            title={S.getLocaleText('udfSelectionPopup.title')}
            content={this.renderDialogContent()}
            canShowCloseButton={false}
            canShowOkButton={false}
            isVisible={this.props.isOpen}
            onDismissDialogBox={this.props.onCancel}
        />
    );
  }
});