import { isNilOrEmpty } from "./CommonHelper";

const getBatchIdsToExclude = (moduleBatches={}, currentBatch={}) =>{
    const {batchId:currentBatchId} = currentBatch;
    const batchIdsToExclude = [currentBatchId]
    moduleBatches?.forEach(batch=>{
        const {batchStatus} = batch;        
        const isCompletedBatch = batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED
        if(isCompletedBatch)
        {
            batchIdsToExclude.push(batch?.batchId);
        }        
    })
    return batchIdsToExclude.join(',');
}


const checkSessionWithinBatchSchedule = (sessionToClone={}, batchesToClone=[]) => {
    const sessionStartDate = moment(sessionToClone?.sessionStartDate)
    const sessionEndDate = moment(sessionToClone?.sessionEndDate)
    let batchName="";

    const isSessionWithinSchedule = batchesToClone?.every((batchToClone)=>{
        const {batchStartDate, batchEndDate} = batchToClone;
        const batchToCloneStartDate = moment(batchStartDate)
        const batchToCloneEndDate = moment(batchEndDate)
        const isSessionStartDateWithinSchedule = sessionStartDate.isBetween(batchToCloneStartDate, batchToCloneEndDate, null, "[]")
        const isSessionEndDateWithinSchedule = sessionEndDate.isBetween(batchToCloneStartDate, batchToCloneEndDate, null, "[]")    
    
        if(!(isSessionStartDateWithinSchedule && isSessionEndDateWithinSchedule)){
            batchName = batchToClone.batchName;
            return false;
        }
        return true;
    })

    const result = {
        batchName:batchName,
        isSessionWithinSchedule: isSessionWithinSchedule
    }
    return result;
}

/*Updated participant Metadata while moving participants from one batch to another*/
const getUpdatedAudienceMeta = (metaInfo, currentBatchId) => {
    const { enrollmentType,
            participantMode, 
            webhookResponse, 
            batchId, 
            viewSource, 
            additionalBatches } = metaInfo;
    const iSSecondaryBatch = additionalBatches?.some(({batchId})=>batchId === currentBatchId);
    const primaryBatchData = {
        enrollmentType,
        participantMode,
        webhookResponse,
        batchId,
        viewSource
    };

    /*Remove the current batch from additionalBatches -> secondary batch*/
    let updatedAdditionalBatches = additionalBatches?.filter(({batchId})=> batchId !== currentBatchId);

    /*Move the primary batch record to additionalBatches array*/
    if(iSSecondaryBatch)
        updatedAdditionalBatches.push(primaryBatchData);

    return updatedAdditionalBatches;
}

const getBatchInstructorIdsToExclude = (moduleBatches, currentBatch) => {
    let batchInstructorsToExclude = new Set();
    const filteredBatches = moduleBatches?.filter((batch)=>{
        return batch.batchId !== currentBatch.batchId
    })
    const moduleBatchesWithInstructors = [...filteredBatches, currentBatch];
    moduleBatchesWithInstructors?.forEach((batch)=>{
        batch?.batchInstructors?.forEach((instructorDetail)=>{
            batchInstructorsToExclude.add(instructorDetail?.userId)
        })
    })

    return Array.from(batchInstructorsToExclude);
}

/**
 * Funtions to check if learner is not allowed to unenroll if registrationDate is closed and isUnenrollRestricted is enabled
 * @param {object} batchMeta 
 * @returns {boolean} - Boolean to restrict unenroll
 */
export const isUnenrollRestrictedFromBatch = (batchMeta = {}) => {
    const { registrationClosingDate = "", isUnenrollRestricted = false, isNominationBatch = false } = batchMeta;
    
    if(!isNilOrEmpty(registrationClosingDate) && !isNominationBatch){
        const isRegistrationClosed =  moment(batchMeta.registrationClosingDate).isBefore(moment());
        return isRegistrationClosed && isUnenrollRestricted;
    }
    return false;
}

/**
 * Checks if learners is waitlisted in a batch
 * @param {*} batchId 
 * @param {*} audienceMeta 
 * @returns 
 */
export const isLearnerWaitlisted = (batchId, audienceMeta)=>{
    let audienceMetaObj = JSON.parse(audienceMeta);
    let isWaitlisted = false;
    if(audienceMetaObj.batchId != batchId){
        audienceMetaObj = audienceMetaObj.additionalBatches?.find((meta)=>{
            return meta.batchId === batchId;
        });
    } 

    if(audienceMetaObj){
        isWaitlisted = audienceMetaObj.participantMode ===  2 // 2 - WAITING
    }

    return isWaitlisted;
}

export {
        getBatchIdsToExclude, 
        checkSessionWithinBatchSchedule, 
        getUpdatedAudienceMeta,
        getBatchInstructorIdsToExclude
        }