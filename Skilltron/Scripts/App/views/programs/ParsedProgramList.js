import React, {PropTypes} from "react";

const ParsedProgramList = (props) => {
    const {toggleParsedPrograms, programsToImport, resetAll, userContext} = props;

    const importedPrograms = programsToImport.map(program => {
        program.notSelectableReason = data => {
            let text = '';
            if(data.isDuplicateSkill) {
                text = S.getLocaleText("programsView.duplicateSkillWarning");
            } else if(!data.isCategoryNameFilled) {
                text = S.getLocaleText("programsView.categoryNameRequiredText");
            }
            return text;
        };
        program.isSelectable = data => {
            return (data.isCategoryNameFilled);
        };
        return program;
    });


    const columns = [
        {
            key: "programName",
            name: S.getLocaleText("programsView.parsedProgramList.programName"),
            cls: "col-sm-4 col-xs-12 break-long-text heading",
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "categoryName",
            name: S.getLocaleText("programsView.parsedProgramList.categoryName"),
            cls: "col-sm-3 col-xs-12 break-long-text heading",
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "skillName",
            name: S.getLocaleText("programsView.parsedProgramList.skillName"),
            cls: "col-sm-4 col-xs-12 break-long-text heading",
            type: Skilltron.model.ColumnType.STRING
        }];

    const closeParsedPrograms = () => {
        toggleParsedPrograms({
            showParsedPrograms: false
        })
    };

    const importPrograms = (selectedPrograms) => {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("programsView.creation.importInProgress")
        });
        const selectedProgramsList = selectedPrograms.map(program => program.data);
        const importSkillOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/importProgramsSkills"),
            parameterString: JSON.stringify({
                programImports: selectedProgramsList,
                userContext
            }),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                closeParsedPrograms();
                resetAll();
            }
        });
        importSkillOperation.submitRequest();
    }

    return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                          ctrCls={"v-span-viewport-below-top-bar gr-full-width col-xs-12 col-lg-10 col-lg-offset-1 "}
                                          rowsData={importedPrograms}
                                          identifierColumn={"rowId"}
                                          searchable={false}
                                          needHorizontalScroll={false}
                                          title={S.getLocaleText("programsView.creation.importHeading")}
                                          proceedButtonLabel={S.getLocaleText("programsView.creation.importButtonLabel")}
                                          onProcessSelection={importPrograms}
                                          onCancel={closeParsedPrograms}
                                          columns={columns}/>
};

ParsedProgramList.propTypes = {
    programsToImport: PropTypes.array.isRequired,
    toggleParsedPrograms: PropTypes.func,
    resetAll: PropTypes.func.isRequired,
    userContext: PropTypes.number.isRequired
}

ParsedProgramList.defaultProps = {
    programsToImport: [],
}

export default ParsedProgramList;
